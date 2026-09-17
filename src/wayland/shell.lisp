(in-package #:sill/wayland)

(defclass shell ()
  ((display :initarg :display :reader display)
   (compositor :initform nil :accessor compositor)
   (shm :initform nil :accessor shm)
   (layer :initform nil :accessor layer)
   (toplevel :initform nil :accessor toplevel)
   (seat :initform nil :accessor seat)
   (pointer :initform nil :accessor pointer)
   (keyboard :initform nil :accessor keyboard)
   (pointer-handler  :initarg :on-pointer  :accessor pointer-handler  :initform nil)
   (keyboard-handler :initarg :on-keyboard :accessor keyboard-handler :initform nil)
   (chrome :initform nil :accessor chrome)
   (by-surface :initform nil :accessor by-surface)))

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
      (when (and (member :pointer capabilities) (null (pointer s)))
        (let ((it (wl-seat.get-pointer (seat s))))
          (setf (pointer s) it)
          (push (%hand-to s #'pointer-handler) (wl-proxy-hooks it))))
      (when (and (member :keyboard capabilities) (null (keyboard s)))
        (let ((it (wl-seat.get-keyboard (seat s))))
          (setf (keyboard s) it)
          (push (%hand-to s #'keyboard-handler) (wl-proxy-hooks it)))))
    (:name (name) (declare (ignore name)))))

(defun open-shell (d &key on-pointer on-keyboard)
  (let* ((s (make-instance 'shell :display d :on-pointer on-pointer
                           :on-keyboard on-keyboard))
         (it (of d))
         (registry (wl-display.get-registry it)))
    (push (evlambda
           (:global (name interface version)
                    (case (alexandria:when-let ((found (find-interface-named interface)))
                                               (class-name found))
                          (wl-compositor
                           (setf (compositor s) (wl-registry.bind registry name
                                                                  'wl-compositor 4)))
                          (wl-shm (setf (shm s) (wl-registry.bind registry name 'wl-shm 1)))
                          (zwlr-layer-shell-v1
                           ;; v4 is what :on-demand needs; v1 only knows none
                           ;; and exclusive, and a surface that wants the
                           ;; keyboard wants it exclusively anyway.
                           (setf (layer s) (wl-registry.bind registry name
                                                             'zwlr-layer-shell-v1
                                                             (min version 4))))
                          (xdg-wm-base
                           (let ((base (wl-registry.bind registry name 'xdg-wm-base 1)))
                             (setf (toplevel s) base)
                             (push (evelambda (:ping (serial)
                                                     (xdg-wm-base.pong base serial)))
                                   (wl-proxy-hooks base))))
                          (wl-seat
                           (let ((it (wl-registry.bind registry name 'wl-seat 5)))
                             (setf (seat s) it)
                             (push (alexandria:curry #'%seat s) (wl-proxy-hooks it)))))))
          (wl-proxy-hooks registry))
    (wl-display-roundtrip it)
    (wl-display-roundtrip it)
    (unless (compositor s) (error "the compositor advertises no wl_compositor"))
    s))
