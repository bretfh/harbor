(in-package #:sill/wm)

(defvar *wm* nil)

(defun the-manager () *wm*)

(defmethod wl:managing ((s wl:screen) d)
  (let ((w (open-manager d :on-render (lambda () (wl:rendering s))
                           :on-chord (lambda (said) (wl:chorded s said)))))
    (when w
      (setf *wm* w (wl:wm-of s) w)
      (setf (wl:chrome (wl:shell-of s)) (manager w))
      (setf *chords-moved*
            (lambda ()
              (let ((it *wm*))
                (when it (wl:hand (wl:pump s)
                                  (lambda () (wants-chords it (chords))))))))
      (wants-chords w (chords)))
    w))

(defmethod wl:rendering ((s wl:screen))
  (dolist (p (wl:panes s))
    (when (and (wl:chromep p) (wl:dirty p))
      (handler-case (wl:render p)
        (error (c) (g:note "rendering ~a: ~a" (wl:name-of p) c))))))

(defmethod wl:chorded ((s wl:screen) said)
  (wl:tell s
           (lambda ()
             (when said
               (let ((answer (press said)))
                 (when (eq answer :pending)
                   (wl:hand (wl:pump s)
                            (lambda () (eat-next (wl:wm-of s)))))))))
  t)

(defun leave-session ()
  (let ((w *wm*))
    (when w (river-window-manager-v1.exit-session (manager w)) t)))

(defun hide (id)
  (let ((w *wm*)) (when w (take w (list (list :hide id))))))

(defun show (id)
  (let ((w *wm*)) (when w (take w (list (list :show id))))))
