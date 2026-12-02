(defpackage #:harbor/read
            (:use #:cl)
            (:local-nicknames (#:g #:harbor/graph) (#:ui #:harbor/ui)
                              (#:mode #:harbor/mode) (#:wl #:harbor/wayland))
            (:export
             #:read-from #:readingp #:read-prompt #:read-query #:read-point
             #:read-candidates #:read-chosen #:read-index #:read-on
             #:read-choose #:read-next #:read-previous #:read-accept #:read-cancel #:read-complete
             #:read-backward #:read-forward
             #:read-insert #:read-delete-backward #:read-delete-forward
             #:read-beginning #:read-end #:read-kill-line #:read-kill-word #:read-clear
             #:matches #:score
             #:line #:make-line #:line-text #:line-point #:line-put #:line-insert
             #:line-delete-backward #:line-delete-forward #:line-move
             #:line-beginning #:line-end #:line-backward #:line-forward
             #:line-kill-line #:line-kill-word #:line-clear))
(in-package #:harbor/read)

(defun %word-start-p (text at)
  (or (zerop at)
      (let ((before (char text (1- at))))
        (or (member before '(#\Space #\- #\_ #\. #\/ #\:) :test #'char=)
            (and (lower-case-p before) (upper-case-p (char text at)))))))

(defun score (query text)
  (let ((qn (length query)) (tn (length text)))
    (cond ((zerop qn) 0)
          ((> qn tn) nil)
          (t (let ((at 0) (points 0) (run 0) (last -2))
               (dotimes (i qn (+ points (if (< tn 24) (- 24 tn) 0)))
                 (let ((found (position (char query i) text :start at :test #'char-equal)))
                   (unless found (return nil))
                   (incf points (if (%word-start-p text found) 10 1))
                   (when (zerop found) (incf points 15))
                   (setf run (if (= found (1+ last)) (1+ run) 0))
                   (incf points (* 4 run))
                   (setf last found at (1+ found)))))))))

(defun matches (query items text-of)
  (if (zerop (length query))
      items
    (let ((scored (loop :for it :in items
                        :for s := (score query (princ-to-string (funcall text-of it)))
                        :when s :collect (cons s it))))
      (mapcar #'cdr (stable-sort scored #'> :key #'car)))))
