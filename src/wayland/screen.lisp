(in-package #:sill/wayland)

(defvar *screens* nil)

(defconstant +left+ #x110)

(defgeneric on-pointer (s sh &rest event))
(defgeneric on-keyboard (s sh &rest event))
(defgeneric on-key (s said)
  ;; nothing is reading until something above says so
  (:method (s said) (declare (ignore s said)) nil))
(defgeneric on-chord (s said))
(defgeneric on-manage (s d) (:method (s d) (declare (ignore s d)) nil))
(defgeneric on-render (s) (:method (s) (declare (ignore s)) nil))

;; A surface that wants the keyboard can only have it if nothing else holds it,
;; and under a compositor sill is itself managing, the thing holding it is
;; sill. Whoever is doing the managing answers this.
(defgeneric on-grab (s wantedp) (:method (s wantedp) (declare (ignore s wantedp)) nil))

(defclass screen ()
  ((name    :initarg :name :reader name :initform "screen")
   (display :initform nil  :accessor display)
   (shell   :initform nil  :accessor shell)
   (pump    :initform nil  :accessor pump)
   (open-panes :initform (make-hash-table :test 'equal :synchronized t)
               :reader open-panes)
   (watching :initform (make-hash-table :test 'equal :synchronized t)
             :reader watching)
   (wm      :initform nil  :accessor wm)
   (keys    :initform (make-keys) :reader keys)
   (pointer :initform (make-pointer) :reader pointer)
   (work-thread :initform nil :accessor work-thread)
   (grabbing :initform nil :accessor grabbing)
   (queue   :initform nil  :accessor queue)
   (lock    :initform (bordeaux-threads:make-lock "sill/screen") :reader lock)
   (gate    :initform (bordeaux-threads:make-condition-variable) :reader gate)
   (thread  :initform nil  :accessor thread)
   (done    :initform nil  :accessor done)))

(defun availablep () (and (uiop:getenv "WAYLAND_DISPLAY") t))

(defun screens () *screens*)

(defun panes (s)
  (let ((all nil))
    (maphash (lambda (name p) (declare (ignore name)) (push p all)) (open-panes s))
    all))

(defun on-work (s thunk)
  (bordeaux-threads:with-lock-held ((lock s))
    (setf (queue s) (append (queue s) (list thunk)))
    (bordeaux-threads:condition-notify (gate s)))
  t)

(defun on-wayland (s thunk) (%hand (pump s) thunk))

(defun %working (s)
  (loop :until (done s)
        :for thunk := (bordeaux-threads:with-lock-held ((lock s))
                        (loop :until (or (queue s) (done s))
                              :do (bordeaux-threads:condition-wait
                                   (gate s) (lock s) :timeout 1))
                        (pop (queue s)))
        :when thunk
          :do (handler-case (funcall thunk)
                (error (c) (g:note "the screen: ~a" c)))))

;; said again once the surface is actually mapped -- asking on the way up is
;; too early for the compositor to have anything to give the keyboard to.
;; and a turn later, not inside the event that mapped it: the compositor has
;; not processed the buffer we attached until this dispatch is over, and it
;; will not hand the keyboard to a surface it has not drawn yet.
(defun %regrab (s)
  (when (grabbing s) (on-grab s t)))

(defun grabbing-pane (s)
  (block nil
    (maphash (lambda (name p) (declare (ignore name)) (when (grabs p) (return p)))
             (open-panes s))
    nil))

(defun %grabbed (s)
  (let ((wanted (block nil
                  (maphash (lambda (name p) (declare (ignore name))
                             (when (grabs p) (return t)))
                           (open-panes s))
                  nil)))
    (unless (eq (and wanted t) (grabbing s))
      (setf (grabbing s) (and wanted t))
      (on-grab s (and wanted t)))))

(defun %tree (it) (g:value (ui:tree it)))
(defun %where (it) (g:value (ui:where it)))

(defun %say-size (s it p &key now)
  (let ((said (list :width (width p) :height (height p))))
    (flet ((put ()
             (unless (equal said (g:value (ui:size it)))
               (setf (g:value (ui:size it)) said))))
      (if now (put) (on-work s #'put)))))

(defun %open-pane-for (s it)
  (let ((name (ui:name it))
        (tree (%tree it)))
    (when (and tree (null (gethash name (open-panes s))))
      (let ((p (make-instance 'pane
                              :name name :shell (shell s) :tree tree
                              :on-resize (lambda (p) (%say-size s it p))
                              :on-mapped (lambda (p) (declare (ignore p))
                                           (%regrab s)))))
        (setf (gethash name (open-panes s)) p)
        (multiple-value-bind (width height) (measure p)
          (setf (width p) width (height p) height)
          (%say-size s it p :now t))
        (let ((where (%where it))
              (windowp (ui:windowp it)))
          (on-wayland s
                (lambda ()
                  (open-pane p where :windowp windowp
                                     :title (or (ui:title it) name))
                  (paint p)
                  (%grabbed s)
                  (g:note "~a is up" name))))))))

(defun %tree-moved (s it)
  (let ((p (gethash (ui:name it) (open-panes s)))
        (tree (%tree it)))
    (cond ((and p tree)
           (on-wayland s (lambda () (setf (tree p) tree) (paint p))))
          ((and (null p) tree (ui:visiblep it)) (%open-pane-for s it))
          (t nil))))

(defun %shown-moved (s it)
  (if (ui:visiblep it)
      (unless (gethash (ui:name it) (open-panes s)) (%open-pane-for s it))
      (let ((p (gethash (ui:name it) (open-panes s))))
        (when p
          (remhash (ui:name it) (open-panes s))
          (on-wayland s (lambda () (close-pane p) (%grabbed s)))))))

(defun %unlisten (s it)
  (let ((name (if (stringp it) it (ui:name it))))
    (dolist (w (gethash name (watching s)))
      (ignore-errors (g:unwatch w)))
    (remhash name (watching s))))

(defun %listen (s it)
  (%unlisten s it)
  (setf (gethash (ui:name it) (watching s))
        (list (g:watch (ui:tree it)
                       (lambda (of said)
                         (declare (ignore of said))
                         (%tree-moved s it))
                       :when :always
                       :name (format nil "screen<-~a" (ui:name it)))
              (g:watch (ui:shown it)
                       (lambda (of said)
                         (declare (ignore of said))
                         (%shown-moved s it))
                       :name (format nil "screen<-~a shown" (ui:name it))))))

(defun %rebind (s it p)
  (%say-size s it p :now t)
  (let ((tree (%tree it)))
    (when tree
      (on-wayland s (lambda () (setf (tree p) tree) (paint p))))))

(defun %surface-declared (s it)
  (%listen s it)
  (let ((p (gethash (ui:name it) (open-panes s))))
    (cond ((not (ui:visiblep it))
           (when p
             (remhash (ui:name it) (open-panes s))
             (on-wayland s (lambda () (close-pane p) (%grabbed s)))))
          (p (%rebind s it p))
          (t (%open-pane-for s it)))))

(defun %surface-forgotten (s name)
  (let ((p (gethash name (open-panes s))))
    (%unlisten s name)
    (remhash name (open-panes s))
    (when p
      (on-wayland s (lambda () (close-pane p) (%grabbed s)
                          (g:note "~a is gone" name))))))

(defun %open-all (s)
  (dolist (it (ui:surfaces)) (%surface-declared s it))
  (g:note "~d surface~:p up" (hash-table-count (open-panes s)))
  s)

(defun %tick (s)
  (let ((again (repeating (keys s))))
    (when again (on-key s again))))

(defun %loop (s)
  (let ((d (display s)))
    (loop :until (done s)
          :do (%tick s)
              (dispatch d)
              (drain (pump s))
              (let ((woke (wait d (pump s) (or (deadline (keys s)) 100))))
                (when woke (drain-wake (pump s)))))))

(defun %attend (s)
  (let ((d (connect)))
    (setf (display s) d
          (pump s) (make-pump))
    (setf (shell s) (open-shell d
                                   :on-pointer (lambda (sh &rest e)
                                                 (apply #'on-pointer s sh e))
                                   :on-keyboard (lambda (sh &rest e)
                                                  (apply #'on-keyboard s sh e))))
    (on-manage s d)
    (setf (work-thread s) (bordeaux-threads:make-thread
                    (lambda () (%working s))
                    :name (format nil "~a-work" (name s))))
    (%open-all s)
    s))

(defun %shut (s)
  (maphash (lambda (name w) (declare (ignore w)) (%unlisten s name))
           (watching s))
  (maphash (lambda (name p)
             (declare (ignore name))
             (ignore-errors (close-pane p)))
           (open-panes s))
  (clrhash (open-panes s))
  (bordeaux-threads:with-lock-held ((lock s))
    (bordeaux-threads:condition-notify (gate s)))
  (when (work-thread s)
    (ignore-errors (bordeaux-threads:join-thread (work-thread s)))
    (setf (work-thread s) nil))
  (when (pump s) (close-pump (pump s)))
  (when (display s) (ignore-errors (disconnect (display s))))
  (setf (display s) nil (shell s) nil (wm s) nil)
  s)

(defun open-screen (&key (name "screen"))
  (let ((s (make-instance 'screen :name name)))
    (push s *screens*)
    (setf (thread s)
          (bordeaux-threads:make-thread
           (lambda ()
             (unwind-protect (progn (%attend s) (%loop s))
               (%shut s)))
           :name name))
    s))

(defun close-screen (&optional s)
  (let ((s (or s (first *screens*))))
    (when s
      (setf (done s) t)
      (when (pump s) (ignore-errors (wake (pump s))))
      (ignore-errors (bordeaux-threads:join-thread (thread s)))
      (setf *screens* (remove s *screens*)))
    s))

(defmethod ui:on-declare ((it ui:surface))
  (let ((s (first *screens*)))
    (when s (on-work s (lambda () (%surface-declared s it))))))

(defmethod ui:on-forget ((it ui:surface))
  (let ((s (first *screens*)))
    (when s (on-work s (lambda () (%surface-forgotten s (ui:name it)))))))

(defmethod on-pointer ((s screen) sh &rest event)
  (let ((at (pointer s)))
    (event-case event
      (:enter (serial surface x y)
       (setf (pointer-serial at) serial
             (pointer-focus at) (pane-at sh surface)
             (pointer-at-x at) x
             (pointer-at-y at) y))
      (:motion (time-ms x y)
       (declare (ignore time-ms))
       (setf (pointer-at-x at) x (pointer-at-y at) y)
       (when (pointer-drag at) (drag s)))
      (:leave (serial surface)
       (declare (ignore serial surface))
       (setf (pointer-focus at) nil))
      (:button (serial time-ms button state)
       (declare (ignore serial time-ms))
       (when (= button +left+)
         (ecase state
           (:pressed (press s))
           (:released (release s)))))
      (:axis (time-ms axis delta)
       (declare (ignore time-ms))
       (when (eq axis :vertical-scroll) (wheel s delta)))
      (:frame ()))))

(defun over (s)
  (let* ((at (pointer s))
         (p (pointer-focus at)))
    (when (and p (tree p))
      (ui:under (tree p) (round (pointer-at-y at)) (round (pointer-at-x at))))))

;; the wheel moves whatever scrolls under the pointer, and nothing else does:
;; a scroll's offset is a slot, so this is the only thing that writes it.
(defun wheel (s delta)
  (let* ((at (pointer s))
         (p (pointer-focus at)))
    (when (and p (tree p))
      (let ((found (ui:scrolling-under (tree p)
                                       (round (pointer-at-y at))
                                       (round (pointer-at-x at)))))
        (when found
          (setf (ui:offset found)
                (max 0 (+ (ui:offset found) (round (* 3 delta)))))
          (paint p))))))

(defun press (s)
  (let ((found (over s)))
    (if (typep found 'ui:slider)
        (progn (setf (pointer-drag (pointer s)) found) (drag s))
        (on-click s))))

(defun drag (s)
  (let ((slider (pointer-drag (pointer s)))
        (p (pointer-focus (pointer s))))
    (when (and slider p)
      (setf (ui:value slider)
            (ui:value-at slider (round (pointer-at-x (pointer s)))))
      (paint p))))

(defun release (s)
  (let ((slider (pointer-drag (pointer s))))
    (when slider
      (setf (pointer-drag (pointer s)) nil)
      (let ((fn (ui:on-change slider)))
        (when fn (on-work s (lambda () (funcall fn (ui:value slider)))))))))

(defun on-click (s)
  (let* ((at (pointer s))
         (p (pointer-focus at)))
    (when (and p (tree p))
      (let ((thunk (ui:clicked-at (tree p)
                                  (round (pointer-at-y at))
                                  (round (pointer-at-x at)))))
        (when thunk (on-work s thunk))))))

(defmethod on-keyboard ((s screen) sh &rest event)
  (declare (ignore sh))
  (let ((k (keys s)))
    (event-case event
      (:keymap (format fd size)
       (assert (eq format :xkb-v1))
       (keymap k fd size))
      (:modifiers (serial depressed latched locked group)
       (declare (ignore serial))
       (modifiers k depressed latched locked group))
      (:key (serial time-ms key state)
       (declare (ignore serial time-ms))
       (case state
         (:pressed (let ((said (pressed k key)))
                     (when said (on-key s said))))
         (:released (released k key))))
      (:enter (serial surface keys) (declare (ignore serial surface keys)))
      (:leave (serial surface)
       (declare (ignore serial surface))
       (forget-held k))
      (:repeat-info (rate delay)
       (setf (keys-rate k) rate (keys-delay k) delay)))))
