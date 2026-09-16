(in-package #:sill/user)

;; The running window manager, open to an editor: sly-connect to 4005 and it
;; is this image you are typing into. (live:stir) after redefining anything a
;; surface is built out of -- nothing it read moved, so nothing else would say
;; the code did.
(live:start)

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

;; A mode is a class, and deriving one is deriving a class. What a chord does
;; is looked for in the mode in force and then in what it was derived from, so
;; this one keeps every global chord and says something more about two of them.
(mode:define-mode reading (mode:mode))

(mode:global-set-key "s-t" (lambda () (setf (g:held (wm:laying)) (make-instance 'wm:tall))))
(mode:global-set-key "s-f" (lambda () (setf (g:held (wm:laying)) (make-instance 'wm:full))))
(mode:global-set-key "s-r" (lambda () (setf (mode:current-mode)
                                            (if (typep (mode:current-mode) 'reading)
                                                'mode:mode
                                                'reading))))

(mode:setq-default 'terminal "foot")
(mode:setq-mode 'reading 'terminal "foot --font=Maple Mono NF:size=16")

(mode:define-key 'reading "s-RET"
  (lambda () (sh:run-line (mode:mode-value 'terminal))))
(mode:define-key 'reading "s-f"
  (lambda () (setf (g:held (wm:laying)) (make-instance 'wm:full :gaps 40))))
