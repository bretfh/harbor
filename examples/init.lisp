(in-package #:harbor/user)

(start-slynk)

(load-config (asdf:system-relative-pathname :harbor "examples/desk.lisp"))

(style ".ticker" :background-color (glass :bg) :border-radius (radius)
                 :padding "8px 14px" :color (color :fg-dim))

(defsurface ticker (:bottom 12 :right 12 :visible t)
  (row :class "ticker" :spacing 8
       (label "up")
       (label (format nil "~dh" (round (sys-uptime) 3600)))))

(defclass margin-note (layout) ())

(defmethod arrange ((l margin-note) ids (a area))
  (let ((n (max 1 (length ids))))
    (loop :for id :in ids
          :for i :from 0
          :collect (placed id :x (x a) :y (+ (y a) (* i (floor (height a) n)))
                              :width (round (width a) 2)
                              :height (floor (height a) n)))))

(setf (layout) (tall :share 2/3 :gaps 6))

(define-mode watching (mode))

(setq-default 'terminal "foot")
(setq-mode 'watching 'terminal "foot --font=Maple Mono NF:size=16")

(global-set-key "s-t" '(setf (layout) (tall :gaps 6)))
(global-set-key "s-f" '(setf (layout) (full)))
(global-set-key "s-m" '(setf (layout) (make-instance 'margin-note :gaps 6)))
(global-set-key "s-r" '(setf (current-mode)
                        (if (typep (current-mode) 'watching) 'mode 'watching)))

(define-key 'watching "s-RET" '(run (mode-value 'terminal)))
(define-key 'watching "s-f"  '(setf (layout) (full :gaps 40)))
