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

;; a theme a config wrote may name only the roles it uses, and the built-in
;; cascade is not allowed to be the thing that breaks it.
(defun %tone (role else)
  (or (%role (theme-palette (themed (active))) role) else))

(defun built-in ()
  (list
   (list "*" (list :border-width "0" :border-style "none" :box-shadow "none"
                   :background-color "transparent" :background-image "none"))
   (list ".window" (list :font-family (css-mono)
                         :font-size (format nil "~apx" (metric :font-px 15))
                         :color (%tone :fg "#ffffff")))
   ;; a widget carries :confirm, so the toolkit ships the look of what asks.
   (list ".confirm" (list :background-color (%tone :bg "#000000")
                          :color (%tone :fg "#ffffff")
                          :border-width "1px" :border-style "solid"
                          :border-color (%tone :border (%tone :fg "#ffffff"))
                          :border-radius (css-rad)
                          :padding "18px" :min-width "260px"))
   (list ".confirm-question" (list :color (%tone :fg "#ffffff") :font-weight "bold"
                                   :padding "0 0 6px 0"))
   (list ".confirm-yes" (list :background-color (%tone :red "#aa3333")
                              :color (%tone :accent-fg (%tone :fg "#ffffff"))
                              :border-radius (css-rad)
                              :padding "8px 18px" :min-width "80px"))
   (list ".confirm-no" (list :background-color (%tone :bg-active (%tone :bg "#222222"))
                             :color (%tone :fg "#ffffff")
                             :border-radius (css-rad)
                             :padding "8px 18px" :min-width "80px"))))

(defvar *sheet*
  (g:derived (lambda () (%compiled (append (built-in) (styles))))))

(defun rules () (held *sheet*))

(defun sheet () *sheet*)
