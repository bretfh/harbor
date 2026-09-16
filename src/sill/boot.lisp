(in-package #:sill)

(defvar *screen* nil)

(defun boot (&key config)
  (load-config config)
  (when (wl:availablep)
    (setf *screen* (wl:open-screen)))
  *screen*)

(defun leave ()
  (when *screen* (wl:close-screen *screen*) (setf *screen* nil))
  (dev:leave)
  (g:stop-work)
  t)

(defun main ()
  (boot)
  (loop (sleep 60)))
