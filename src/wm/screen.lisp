(in-package #:sill/wm)

(defvar *wm* nil)
(defvar *watching* nil)
(defvar *laid* nil)

(defun the-manager () *wm*)

(defmethod wl:managing ((s wl:screen) d)
  (let ((w (open-manager d :on-render (lambda () (wl:rendering s))
                           :on-chord (lambda (said) (wl:chorded s said)))))
    (when w
      (setf *wm* w (wl:wm-of s) w)
      (setf (wl:chrome (wl:shell-of s)) (manager w))
      ;; what the compositor is asked to hand over is what is in force here,
      ;; so a mode that binds a chord -- or is entered -- re-asks by itself.
      (when *watching* (g:unwatch *watching*))
      (setf *watching*
            (g:watch (mode:chords-in-force)
                     (lambda (of chords)
                       (declare (ignore of))
                       (wl:hand (wl:pump s)
                                (lambda () (wants-chords w chords))))
                     :name "wm<-chords"))
      (wants-chords w (g:held (mode:chords-in-force)))
      ;; arrange runs inside a manage transaction, so a layout that moved has
      ;; to ask for one; nothing else would notice it had.
      (when *laid* (g:unwatch *laid*))
      (setf *laid*
            (g:watch (laying)
                     (lambda (of said)
                       (declare (ignore of said))
                       (wl:hand (wl:pump s) (lambda () (cycle w))))
                     :name "wm<-laying")))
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
               (let ((answer (mode:press said)))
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
