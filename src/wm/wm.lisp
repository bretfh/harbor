(in-package #:sill/wm)

(defparameter +all-edges+ '(:top :bottom :left :right))

(defclass window ()
  ((of      :initarg :of      :reader of)
   (node-of :initarg :node    :accessor node-of :initform nil)
   (id      :initarg :id      :reader id)
   (title   :initform ""      :accessor title)
   (app     :initform ""      :accessor app)
   (width    :initform 0       :accessor width)
   (height    :initform 0       :accessor height)
   (hidden  :initform nil     :accessor hidden)
   (clip    :initform nil     :accessor clip)
   (stacking :initform nil    :accessor stacking)))

(defclass wm ()
  ((manager :initarg :manager :reader manager)
   (layers  :initarg :layers  :accessor layers  :initform nil)
   (chords  :initarg :chords  :accessor chords-of :initform nil)
   (asking  :initform nil     :accessor asking)
   (grabbed :initform nil     :accessor grabbed)
   (defaultp :initform nil    :accessor defaultp)
   (windows :initform nil     :accessor windows-of)
   (outputs :initform nil     :accessor outputs-of)
   (seats   :initform nil     :accessor seats)
   (focused :initform nil     :accessor focused-of)
   (counter :initform 0       :accessor counter)
   (on-render :initarg :on-render :accessor on-render :initform nil)
   (dirty   :initform t       :accessor dirty)))

(defun %window (w proxy)
  (let ((it (make-instance 'window :of proxy :id (incf (counter w)))))
    (push it (windows-of w))
    it))

(defun %window-at (w proxy) (find proxy (windows-of w) :key #'of))

(defun %by-id (w id)
  (find (princ-to-string id) (windows-of w)
        :key (lambda (each) (princ-to-string (id each)))
        :test #'equal))

(defun %forget (w it)
  (setf (windows-of w) (remove it (windows-of w)))
  (when (eq it (focused-of w)) (setf (focused-of w) nil))
  (setf (dirty w) t))

(defvar *windows* (g:name-place 'windows (g:make-cell nil)))
(defvar *outputs* (g:name-place 'outputs (g:make-cell nil)))
(defvar *current* (g:name-place 'current-window (g:make-cell nil)))
(defvar *layout* (g:name-place 'layout (g:make-cell (make-instance 'tall))))

(defun windows () (g:value *windows*))
(defun outputs () (g:value *outputs*))
(defun current-window () (g:value *current*))
(defun layout () (g:value *layout*))
(defun (setf layout) (it) (setf (g:value *layout*) it))

(defun %publish (w)
  (setf (g:value *windows*)
        (loop :for each :in (reverse (windows-of w))
              :collect (list :id (id each) :title (title each)
                             :app (app each)
                             :size (list (width each) (height each))
                             :hidden (hidden each))))
  (setf (g:value *outputs*)
        (loop :for each :in (outputs-of w)
              :collect (list :name (getf each :name)
                             :position (list (getf each :x) (getf each :y))
                             :size (list (getf each :width) (getf each :height))
                             :area (or (getf each :area)
                                       (list (getf each :x) (getf each :y)
                                             (getf each :width)
                                             (getf each :height))))))
  (setf (g:value *current*) (and (focused-of w) (id (focused-of w))))
  w)

(defun %area (w)
  (let ((out (first (outputs-of w))))
    (if out
        (destructuring-bind (x y width height)
            (or (getf out :area)
                (list (getf out :x) (getf out :y)
                      (getf out :width) (getf out :height)))
          (area :x x :y y :width width :height height))
        (area :width 1920 :height 1080))))

(defun %lay-out (w)
  (apply-layout w (arrange (layout)
                           (mapcar #'id (reverse (windows-of w)))
                           (%area w))))

(defun %shown (w it x y width height clip stack)
  (unless (and (= width (width it)) (= height (height it)))
    (setf (width it) width (height it) height)
    (river-window-v1.propose-dimensions (of it) width height))
  (unless (node-of it)
    (setf (node-of it) (river-window-v1.get-node (of it))))
  (when (hidden it)
    (river-window-v1.show (of it))
    (setf (hidden it) nil))
  (unless (equal clip (clip it))
    (setf (clip it) clip)
    (if clip
        (destructuring-bind (cx cy cw ch) clip
          (river-window-v1.set-clip-box (of it) cx cy cw ch))
        (river-window-v1.set-clip-box (of it) 0 0 width height)))
  (river-node-v1.set-position (node-of it) x y)
  (river-window-v1.set-tiled (of it) +all-edges+)
  (setf (stacking it) stack)
  (case stack
    (:bottom (river-node-v1.place-bottom (node-of it)))
    ((nil :top) (river-node-v1.place-top (node-of it)))
    (t (let ((over (%by-id w stack)))
         (if (and over (node-of over))
             (river-node-v1.place-above (node-of it) (node-of over))
             (river-node-v1.place-top (node-of it))))))
  w)

(defun %gone (it)
  (unless (hidden it)
    (river-window-v1.hide (of it))
    (setf (hidden it) t))
  it)

(defun apply-layout (w placements)
  (let ((named nil))
    (dolist (each placements)
      (let ((it (%by-id w (id each))))
        (when it
          (push it named)
          (%shown w it (x each) (y each) (width each) (height each)
                  (clip each) (stacking each)))))
    (dolist (it (windows-of w) w)
      (unless (member it named) (%gone it)))))

(defun %window-events (w it)
  (push (evlambda
          (:title (title) (setf (title it) (or title "")) (setf (dirty w) t))
          (:app-id (app-id) (setf (app it) (or app-id "")) (setf (dirty w) t))
          (:closed ()
           (%forget w it)
           (ignore-errors
             (river-window-v1.destroy (of it))))
          (:dimensions (width height)
           (setf (width it) width (height it) height))
          (:dimensions-hint (min-width min-height max-width max-height)
           (declare (ignore min-width min-height max-width max-height)))
          (:parent (parent) (declare (ignore parent)))
          (:decoration-hint (hint) (declare (ignore hint)))
          (:presentation-hint (hint) (declare (ignore hint)))
          (:identifier (identifier) (declare (ignore identifier)))
          (:unreliable-pid (pid) (declare (ignore pid)))
          (:capture-sessions (count) (declare (ignore count)))
          (:pointer-move-requested (seat) (declare (ignore seat)))
          (:pointer-resize-requested (seat edges) (declare (ignore seat edges)))
          (:show-window-menu-requested (x y) (declare (ignore x y)))
          (:maximize-requested () (river-window-v1.inform-unmaximized (of it)))
          (:unmaximize-requested () (river-window-v1.inform-unmaximized (of it)))
          (:fullscreen-requested (output)
           (declare (ignore output))
           (river-window-v1.inform-not-fullscreen (of it)))
          (:exit-fullscreen-requested ()
           (river-window-v1.inform-not-fullscreen (of it)))
          (:minimize-requested () nil))
        (wl-proxy-hooks (of it))))

(defun %layer-output (w out)
  (let ((it (and (layers w)
                 (river-layer-shell-v1.get-output (layers w)
                                                  (getf out :proxy)))))
    (when it
      (setf (getf out :layer) it)
      (push (evlambda
              (:non-exclusive-area (x y width height)
               (setf (getf out :area) (list x y width height))
               (setf (dirty w) t)))
            (wl-proxy-hooks it)))
    it))

(defun %output-events (w proxy)
  (let ((out (list :proxy proxy :name 0 :x 0 :y 0 :width 0 :height 0
                   :layer nil :area nil)))
    (push out (outputs-of w))
    (%layer-output w out)
    (push (evlambda
            (:wl-output (name) (setf (getf out :name) name))
            (:position (x y) (setf (getf out :x) x (getf out :y) y))
            (:dimensions (width height)
             (setf (getf out :width) width (getf out :height) height)
             (setf (dirty w) t))
            (:removed ()
             (setf (outputs-of w) (remove out (outputs-of w)))
             (setf (dirty w) t)))
          (wl-proxy-hooks proxy))
    out))

(defun ask-for-chords (w chords)
  (setf (asking w) chords)
  (when (manager w) (river-window-manager-v1.manage-dirty (manager w)))
  chords)

(defmethod eat-next ((w wm)) (eat-next (chords-of w)))

(defun %seat-events (w proxy)
  (push proxy (seats w))
  (%attach (chords-of w) proxy)
  (push (evlambda
          (:wl-seat (name) (declare (ignore name)))
          (:window-interaction (window)
           (let ((it (%window-at w window)))
             (when it (setf (focused-of w) it (dirty w) t))
             ;; while a surface of ours holds the keyboard, interacting with a
             ;; window must not take it back
             (unless (grabbed w) (river-seat-v1.focus-window proxy window))))
          (:shell-surface-interaction (shell-surface)
           (declare (ignore shell-surface)))
          (:pointer-enter (window) (declare (ignore window)))
          (:pointer-leave () nil)
          (:pointer-position (x y) (declare (ignore x y)))
          (:op-delta (dx dy) (declare (ignore dx dy)))
          (:op-release () nil)
          (:removed () (setf (seats w) (remove proxy (seats w)))))
        (wl-proxy-hooks proxy))
  proxy)

(defun cycle (w)
  (when (and w (manager w))
    (river-window-manager-v1.manage-dirty (manager w))
    t))

(defun %default-output (w)
  (unless (defaultp w)
    (let ((out (find-if (lambda (each) (getf each :layer)) (outputs-of w))))
      (when out
        (river-layer-shell-output-v1.set-default (getf out :layer))
        (setf (defaultp w) t)))))

(defun %manage (w)
  (%default-output w)
  ;; a surface of ours holds the keyboard: say so every cycle, because the
  ;; surface is mapped a beat after it asked and focus is decided then
  (when (asking w) (%bind (chords-of w) (asking w)) (setf (asking w) nil))
  (%lay-out w)
  (river-window-manager-v1.manage-finish (manager w))
  (when (dirty w)
    (%publish w)
    (setf (dirty w) nil)))

(defun %focus (w id)
  (let ((it (%by-id w id)))
    (when it
      (setf (focused-of w) it)
      (dolist (seat (seats w) t)
        (river-seat-v1.focus-window seat (of it))))))

(defun %close (w)
  (let ((it (focused-of w)))
    (when it (river-window-v1.close (of it)) t)))

(defun %step (w by)
  (let* ((all (reverse (windows-of w)))
         (at (position (focused-of w) all)))
    (when (and all at)
      (%focus w (id (nth (mod (+ at by) (length all)) all))))))

(defun %request (w wants)
  (dolist (each wants w)
    (let ((verb (first each)) (arguments (rest each)))
      (case verb
        (:focus (%focus w (first arguments)))
        (:close (%close w))
        (:next (%step w 1))
        (:previous (%step w -1))
        (:hide (let ((it (%by-id w (first arguments)))) (when it (%gone it))))
        (:show (let ((it (%by-id w (first arguments))))
                 (when (and it (hidden it))
                   (river-window-v1.show (of it))
                   (setf (hidden it) nil))))
        (:exit (river-window-manager-v1.exit-session (manager w)))
        (t nil)))
    (setf (dirty w) t)))

(defun open-manager (d &key on-render on-chord)
  (let* ((it (of d))
         (registry (wl-display.get-registry it))
         (found nil)
         (layers nil)
         (chords nil))
    (push (evlambda
            (:global (name interface version)
             (case (alexandria:when-let ((c (find-interface-named interface)))
                     (class-name c))
               (river-window-manager-v1
                (setf found (wl-registry.bind registry name
                                              'river-window-manager-v1
                                              (min version 5))))
               (river-layer-shell-v1
                (setf layers (wl-registry.bind registry name
                                               'river-layer-shell-v1
                                               (min version 1))))
               (river-xkb-bindings-v1
                (setf chords (wl-registry.bind registry name
                                               'river-xkb-bindings-v1
                                               (min version 2)))))))
          (wl-proxy-hooks registry))
    (wl-display-roundtrip it)
    (when found
      (let ((w (make-instance 'wm :manager found :layers layers
                                  :chords (make-chords chords :handler on-chord)
                                  :on-render on-render)))
        (push (evlambda
                (:window (window) (%window-events w (%window w window)))
                (:output (output) (%output-events w output))
                (:seat (seat) (%seat-events w seat))
                (:manage-start () (%manage w))
                (:render-start ()
                 (when (on-render w) (funcall (on-render w)))
                 (river-window-manager-v1.render-finish found))
                (:session-locked () nil)
                (:session-unlocked () nil)
                (:unavailable ()
                 (g:note "another window manager has this compositor")
                 (ignore-errors
                   (river-window-manager-v1.destroy found)))
                (:finished ()
                 (ignore-errors
                   (river-window-manager-v1.destroy found))))
              (wl-proxy-hooks found))
        (wl-display-roundtrip it)
        (g:note "sill is the window manager")
        w))))

(defvar *wm* nil)
(defvar *watching* nil)
(defvar *laid* nil)

(defmethod wl:on-manage ((s wl:screen) d)
  (let ((w (open-manager d :on-render (lambda () (wl:on-render s))
                           :on-chord (lambda (said) (wl:on-chord s said)))))
    (when w
      (setf *wm* w (wl:wm s) w)
      (setf (wl:chrome (wl:shell s)) (manager w))
      ;; what the compositor is asked to hand over is what is in force here,
      ;; so a mode that binds a chord -- or is entered -- re-asks by itself.
      (when *watching* (g:unwatch *watching*))
      (setf *watching*
            (g:watch (g:place 'mode:chords-in-force)
                     (lambda (of chords)
                       (declare (ignore of))
                       (wl:on-wayland s (lambda () (ask-for-chords w chords))))
                     :name "wm<-chords"))
      (ask-for-chords w (mode:chords-in-force))
      ;; arrange runs inside a manage transaction, so a layout that moved has
      ;; to ask for one; nothing else would notice it had.
      (when *laid* (g:unwatch *laid*))
      (setf *laid*
            (g:watch (g:place 'layout)
                     (lambda (of said)
                       (declare (ignore of said))
                       (wl:on-wayland s (lambda () (cycle w))))
                     :name "wm<-layout")))
    w))

(defmethod wl:on-render ((s wl:screen))
  (dolist (p (wl:panes s))
    (when (and (wl:chromep p) (wl:dirty p))
      (handler-case (wl:render p)
        (error (c) (g:note "on-render ~a: ~a" (wl:name p) c))))))

;; A surface of ours wants the keyboard. Under river the window manager is what
;; holds it, and that is us, so we put it down and pick it up again after.
(defmethod wl:on-grab ((s wl:screen) wantedp)
  (let ((w *wm*))
    (when w
      (setf (grabbed w) (and wantedp t))
      (dolist (seat (seats w))
        (if wantedp
            (river-seat-v1.clear-focus seat)
            (let ((it (focused-of w)))
              (when it (river-seat-v1.focus-window seat (of it))))))
      (cycle w)))
  t)

(defmethod wl:on-chord ((s wl:screen) said)
  (wl:on-work s
              (lambda ()
                (when said
                  (let ((answer (mode:press said)))
                    (when (eq answer :pending)
                      (wl:on-wayland s (lambda () (eat-next (wl:wm s)))))))))
  t)

;;; The verbs a config says. Each names the window it means, or the one that
;;; is focused, and none of them is handed a manager.

(defun end-session ()
  (let ((w *wm*))
    (when w (river-window-manager-v1.exit-session (manager w)) t)))

(defun window-focus (id)
  (let ((w *wm*)) (when w (%focus w id))))

(defun window-close (&optional id)
  (let ((w *wm*))
    (when w (if id (%request w (list (list :focus id) (list :close))) (%close w)))))

(defun window-next () (let ((w *wm*)) (when w (%step w 1))))

(defun window-previous () (let ((w *wm*)) (when w (%step w -1))))

(defun window-hide (id)
  (let ((w *wm*)) (when w (%request w (list (list :hide id))))))

(defun window-show (id)
  (let ((w *wm*)) (when w (%request w (list (list :show id))))))
