(in-package #:sill/user)

;; The running window manager, open to an editor: sly-connect to 4005 and it is
;; this image you are typing into. (refresh) after redefining anything a surface
;; is built out of -- nothing it read moved, so nothing else would say the code
;; did.
(start-slynk)

;; What sill shows with no config at all, to start from.
(load-config (asdf:system-relative-pathname :sill "examples/desk.lisp"))

;; A surface is four numbers: which edges it is anchored to and how far off
;; each. This one is a strip along the bottom right, out of the way.
(style ".ticker" :background-color (glass :bg) :border-radius (radius)
                 :padding "8px 14px" :color (color :fg-dim))

(defsurface ticker (:bottom 12 :right 12 :visible t)
  (row :class "ticker" :spacing 8
       (label "up")
       (label (format nil "~dh" (round (sys-uptime) 3600)))))

;; A layout is a class with one ARRANGE method. This one puts every window in
;; one column down the left and leaves the right half empty to read in.
(defclass margin-note (layout) ())

(defmethod arrange ((l margin-note) ids (a area))
  (let ((n (max 1 (length ids))))
    (loop :for id :in ids
          :for i :from 0
          :collect (placed id :x (x a) :y (+ (y a) (* i (floor (height a) n)))
                              :width (round (width a) 2)
                              :height (floor (height a) n)))))

(setf (layout) (tall :share 2/3 :gaps 6))

;; A mode is a class, and deriving one is deriving a class. What a chord does
;; is looked for in the mode in force and then in what it was derived from, so
;; this one keeps every global chord and says something more about two of them.
(define-mode reading (mode))

(setq-default 'terminal "foot")
(setq-mode 'reading 'terminal "foot --font=Maple Mono NF:size=16")

(global-set-key "s-t" '(setf (layout) (tall :gaps 6)))
(global-set-key "s-f" '(setf (layout) (full)))
(global-set-key "s-m" '(setf (layout) (make-instance 'margin-note :gaps 6)))
(global-set-key "s-r" '(setf (current-mode)
                        (if (typep (current-mode) 'reading) 'mode 'reading)))

(define-key 'reading "s-RET" '(run (mode-value 'terminal)))
(define-key 'reading "s-f"   '(setf (layout) (full :gaps 40)))
