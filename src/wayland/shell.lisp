(in-package #:harbor/wayland)

(defstruct (output (:copier nil))
  global proxy (scale 1) name (x 0) (y 0) (width 0) (height 0))

(defclass shell ()
  ((display :initarg :display :reader display)
   (compositor :initform nil :accessor compositor)
   (shm :initform nil :accessor shm)
   (layer :initform nil :accessor layer)
   (toplevel :initform nil :accessor toplevel)
   (seat :initform nil :accessor seat)
   (pointer :initform nil :accessor pointer)
   (cursors :initform nil :accessor cursors)
   (cursor-device :initform nil :accessor cursor-device)
   (locker :initform nil :accessor locker)
   (idler :initform nil :accessor idler)
   (decorations :initform nil :accessor decorations)
   (session-lock :initform nil :accessor session-lock)
   (lockedp :initform nil :accessor lockedp)
   (keyboard :initform nil :accessor keyboard)
   (pointer-handler  :initarg :on-pointer  :accessor pointer-handler  :initform nil)
   (keyboard-handler :initarg :on-keyboard :accessor keyboard-handler :initform nil)
   (chrome :initform nil :accessor chrome)
   (outputs :initform nil :accessor outputs)
   (scale-handler :initarg :on-scale :accessor scale-handler :initform nil)
   (by-surface :initform nil :accessor by-surface)))

(defun output-by-proxy (sh proxy)
  (find proxy (outputs sh) :key #'output-proxy))

(defun output-by-global (sh global)
  (find global (outputs sh) :key #'output-global))

(defun output-named (sh named)
  (let ((named (princ-to-string named)))
    (or (find named (outputs sh)
              :key (lambda (out) (or (output-name out) ""))
              :test #'string-equal)
        (find named (outputs sh)
              :key (lambda (out) (princ-to-string (output-global out)))
              :test #'string=))))

(defun output-holding (sh x y)
  (find-if (lambda (out)
             (let ((scale (max 1 (output-scale out))))
               (and (<= (output-x out) x
                        (+ (output-x out)
                           (max 1 (floor (output-width out) scale)) -1))
                    (<= (output-y out) y
                        (+ (output-y out)
                           (max 1 (floor (output-height out) scale)) -1)))))
           (outputs sh)))

(defun %scaled (sh)
  (let ((does (scale-handler sh)))
    (when does (funcall does sh))))

(defun %open-output (sh registry global version)
  (let* ((it (wl-registry.bind registry global 'wl-output (min version 4)))
         (out (make-output :global global :proxy it)))
    (setf (outputs sh) (append (outputs sh) (list out)))
    (push (evlambda
            (:geometry (x y width height subpixel maker model transform)
             (declare (ignore width height subpixel maker model transform))
             (setf (output-x out) x (output-y out) y))
            (:mode (flags width height refresh)
             (declare (ignore flags refresh))
             (setf (output-width out) width (output-height out) height))
            (:scale (scale)
             (unless (eql scale (output-scale out))
               (setf (output-scale out) (max 1 scale))
               (%scaled sh)))
            (:name (name) (setf (output-name out) name))
            (:description (description) (declare (ignore description)))
            (:done () (%scaled sh)))
          (wl-proxy-hooks it))
    out))

(defun pane-at (s surface)
  (cdr (assoc surface (by-surface s))))

(defun %remember (s surface p) (push (cons surface p) (by-surface s)))

(defun %forget (s p)
  (setf (by-surface s) (remove p (by-surface s) :key #'cdr)))

(defun %hand-to (s reader)
  (lambda (&rest event)
    (let ((it (funcall reader s)))
      (when it (apply it s event)))))

(defun %seat (s &rest event)
  (event-case event
    (:capabilities (capabilities)
      (cond ((not (member :pointer capabilities))
             (when (pointer s)
               (ignore-errors (wl-pointer.release (pointer s)))
               (setf (pointer s) nil)))
            ((null (pointer s))
             (let ((it (wl-seat.get-pointer (seat s))))
               (setf (pointer s) it)
               (when (cursors s)
                 (setf (cursor-device s) (wp-cursor-shape-manager-v1.get-pointer (cursors s) it)))
               (push (%hand-to s #'pointer-handler) (wl-proxy-hooks it)))))
      (cond ((not (member :keyboard capabilities))
             (when (keyboard s)
               (ignore-errors (wl-keyboard.release (keyboard s)))
               (setf (keyboard s) nil)))
            ((null (keyboard s))
             (let ((it (wl-seat.get-keyboard (seat s))))
               (setf (keyboard s) it)
               (push (%hand-to s #'keyboard-handler) (wl-proxy-hooks it))))))
    (:name (name) (declare (ignore name)))))

(defun open-shell (d &key on-pointer on-keyboard on-scale)
  (let* ((s (make-instance 'shell :display d :on-pointer on-pointer
                           :on-keyboard on-keyboard :on-scale on-scale))
         (it (of d))
         (registry (wl-display.get-registry it)))
    (push (evlambda
           (:global (name interface version)
                    (case (alexandria:when-let ((found (find-interface-named interface)))
                                               (class-name found))
                          (ext-session-lock-manager-v1
                           (setf (locker s) (wl-registry.bind registry name
                                                              'ext-session-lock-manager-v1 1)))
                          (zxdg-decoration-manager-v1
                           (setf (decorations s) (wl-registry.bind registry name
                                                                   'zxdg-decoration-manager-v1 1)))
                          (ext-idle-notifier-v1
                           (setf (idler s) (wl-registry.bind registry name
                                                             'ext-idle-notifier-v1 1)))
                          (wp-cursor-shape-manager-v1
                           (setf (cursors s) (wl-registry.bind registry name
                                                               'wp-cursor-shape-manager-v1 1)))
                          (wl-compositor
                           (setf (compositor s) (wl-registry.bind registry name
                                                                  'wl-compositor 4)))
                          (wl-shm (setf (shm s) (wl-registry.bind registry name 'wl-shm 1)))
                          (zwlr-layer-shell-v1

                           (setf (layer s) (wl-registry.bind registry name
                                                             'zwlr-layer-shell-v1
                                                             (min version 4))))
                          (xdg-wm-base
                           (let ((base (wl-registry.bind registry name 'xdg-wm-base 1)))
                             (setf (toplevel s) base)
                             (push (evelambda (:ping (serial)
                                                     (xdg-wm-base.pong base serial)))
                                   (wl-proxy-hooks base))))
                          (wl-output (%open-output s registry name version))
                          (wl-seat
                           (let ((it (wl-registry.bind registry name 'wl-seat 5)))
                             (setf (seat s) it)
                             (push (alexandria:curry #'%seat s) (wl-proxy-hooks it)))))))
          (wl-proxy-hooks registry))
    (wl-display-roundtrip it)
    (wl-display-roundtrip it)
    (unless (compositor s) (error "the compositor advertises no wl_compositor"))
    s))

(defun idle-after (sh seconds idled resumed)
  (when (and (idler sh) (seat sh))
    (let ((it (ext-idle-notifier-v1.get-idle-notification (idler sh)
                                                          (round (* 1000 seconds)) (seat sh))))
      (push (evlambda
              (:idled () (funcall idled))
              (:resumed () (funcall resumed)))
            (wl-proxy-hooks it))
      it)))

(defun forget-idle (it)
  (when it (ignore-errors (ext-idle-notification-v1.destroy it))))
