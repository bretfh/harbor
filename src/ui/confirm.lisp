(in-package #:sill/ui)

(defvar *asking* (g:value nil))

(defun asking () (held *asking*))

(defun %answer (yes)
  (let ((had (held *asking*)))
    (setf (held *asking*) nil)
    (let ((s (surface "confirm")))
      (when s (setf (held (shown s)) nil)))
    (when (and yes had)
      (handler-case (funcall (cdr had))
        (error (c) (g:note "~a: ~a" (car had) c))))
    t))

(defun %asked ()
  (let ((had (held *asking*)))
    (column :class "confirm" :align :stretch :spacing 12
      (label (if had (car had) "") :class "confirm-question")
      (row :align :center :spacing 10
        (button :class "confirm-no" :on-click (lambda () (%answer nil))
                (center (label "No")))
        (button :class "confirm-yes" :on-click (lambda () (%answer t))
                (center (label "Yes")))))))

(defmethod confirming (question thunk)
  (let ((s (or (surface "confirm")
               (make-surface "confirm" #'%asked :as 'overlay :starts :down))))
    (setf (held *asking*) (cons (princ-to-string question) thunk))
    (setf (held (shown s)) t)
    s))
