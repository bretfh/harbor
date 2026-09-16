(in-package #:sill/ui)

(defvar *rules* (g:value nil))

(defun css-glass (role &optional (a (metric :opacity 0.4)))
  (let ((rgb (unhex (color role))))
    (format nil "rgba(~d, ~d, ~d, ~a)" (first rgb) (second rgb) (third rgb) a)))

(defun css-rad () (format nil "~apx" (metric :radius 8)))

(defun css-mono () (format nil "~s, monospace" (metric :font "Maple Mono NF")))

(defgeneric selector (it)
  (:method ((it string)) it)
  (:method ((it symbol)) (format nil ".~(~a~)" (symbol-name it)))
  (:method ((it cons)) (format nil "~{.~(~a~)~}" (mapcar #'symbol-name it))))

(defun styles () (held *rules*))

(defun style (selector properties)
  (first (put-rules (list (list selector properties)))))

(defun put-rules (pairs)
  (let ((had (held *rules*)))
    (dolist (each pairs)
      (let ((text (selector (first each))))
        (setf had (append (remove text had :key #'first :test #'string=)
                          (list (list text (second each)))))))
    (setf (held *rules*) had)))

(defun drop-rules (selectors)
  (setf (held *rules*)
        (remove-if (lambda (rule)
                     (member (first rule) (mapcar #'selector selectors)
                             :test #'string=))
                   (held *rules*))))

(defun built-in ()
  (list
   (list "*" (list :border-width "0" :border-style "none" :box-shadow "none"
                   :background-color "transparent" :background-image "none"))
   (list ".window" (list :font-family (css-mono)
                         :font-size (format nil "~apx" (metric :font-px 15))
                         :color (color :fg)))))

(defvar *sheet*
  (g:derived (lambda () (%compiled (append (built-in) (styles))))))

(defun rules () (held *sheet*))
