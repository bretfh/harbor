(in-package #:sill/user)

;; What sill shows with no config at all, to start from.
(desk:bring-up)

;; A role is a class with one anchor method, so a config writes its own: this
;; one is a strip along the bottom right, out of the way.
(defclass ticker (overlay) ())

(defmethod shows ((r ticker)) :always)

(defmethod anchor ((r ticker) width height)
  (placing :edges '(:bottom :right) :width width :height height
           :margin (inset :right 12 :bottom 12)))

(style ".ticker" (list :background-color (css-glass :bg)
                       :border-radius (css-rad) :padding "8px 14px"
                       :color (color :fg-dim)))

(defsurface ticker (:as 'ticker)
  (row :class "ticker" :spacing 8
       (label "up")
       (label (format nil "~dh" (round (or (held (dev:sys-uptime)) 0) 3600)))))

;; A layout is a class with one arrange method. This one gives the first window
;; the left two thirds and stacks the rest down the right.
(defclass two-thirds (wm:tall) ()
  (:default-initargs :share 2/3))

(setf (g:held (wm:laying)) (make-instance 'two-thirds :gaps 6))

(wm:bind "s-t" (lambda () (setf (g:held (wm:laying)) (make-instance 'wm:tall))))
(wm:bind "s-f" (lambda () (setf (g:held (wm:laying)) (make-instance 'wm:full))))
