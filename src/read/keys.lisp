(in-package #:sill/read)

;;; The keymap, which is a mode like any other: a chord is looked for here and
;;; then in what this was derived from, so every global chord still stands
;;; while a prompt is up. A key that is bound to nothing and stands for a
;;; character types it.

(mode:define-mode reading (mode:mode))

(dolist (each '(("RET"      read-accept)
                ("C-j"      read-accept)
                ("Escape"   read-cancel)
                ("C-g"      read-cancel)
                ("C-n"      read-next)
                ("Down"     read-next)
                ("C-p"      read-previous)
                ("Up"       read-previous)
                ("TAB"      read-complete)
                ("DEL"      read-delete-backward)
                ("C-d"      read-delete-forward)
                ("Delete"   read-delete-forward)
                ("C-a"      read-beginning)
                ("Home"     read-beginning)
                ("C-e"      read-end)
                ("End"      read-end)
                ("C-b"      read-backward)
                ("Left"     read-backward)
                ("C-f"      read-forward)
                ("Right"    read-forward)
                ("C-k"      read-kill-line)
                ("C-w"      read-kill-word)
                ("C-u"      read-clear)))
  (destructuring-bind (chord does) each
    (mode:define-key 'reading chord (symbol-function does))))

;;; Where a key goes. The compositor hands back the chords it was asked for and
;;; everything else reaches the surface holding the keyboard, so both arrive at
;;; MODE:PRESS. A chord bound to nothing, while a prompt is up, types itself.

(setf mode:*unbound*
      (lambda (chord)
        (when (readingp)
          (let ((text (mode:self-inserting chord)))
            (when text (read-insert text) :taken)))))

(defmethod wl:on-key ((s wl:screen) spec)
  (wl:on-work s (lambda () (mode:press spec)))
  t)
