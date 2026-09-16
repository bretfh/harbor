(in-package #:sill/test)

(def-suite mode :in all)
(in-suite mode)

(mode:define-mode desktop (mode:mode))
(mode:define-mode reading (desktop))

(defun forget-them ()
  (setf (mode:current-mode) nil)
  (dolist (each '("s-x" "s-y" "s-z" "s-c s-r"))
    (dolist (m (list (mode:global-map) 'desktop 'reading))
      (mode:undefine-key m each))))

(test what-a-chord-does-globally-it-does-in-every-mode
  (forget-them)
  (let ((said nil))
    (mode:global-set-key "s-x" (lambda () (push :global said)))
    (mode:with-mode 'reading
      (is (eq :taken (mode:press "s-x"))))
    (is (equal '(:global) said))
    (forget-them)))

(test a-mode-says-what-it-says-and-inherits-the-rest
  (forget-them)
  (let ((said nil))
    (mode:global-set-key "s-x" (lambda () (push :global said)))
    (mode:global-set-key "s-y" (lambda () (push :also-global said)))
    (mode:define-key 'reading "s-x" (lambda () (push :reading said)))
    (mode:with-mode 'reading
      (mode:press "s-x")
      (mode:press "s-y"))
    (is (equal '(:also-global :reading) said))
    (forget-them)))

(test what-a-mode-was-derived-from-is-looked-in-next
  (forget-them)
  (let ((said nil))
    (mode:define-key 'desktop "s-z" (lambda () (push :desktop said)))
    (mode:with-mode 'reading (mode:press "s-z"))
    (is (equal '(:desktop) said))
    (mode:with-mode (mode:global-map) (is (eq :unbound (mode:press "s-z"))))
    (forget-them)))

(test a-value-is-looked-for-the-same-way
  (mode:setq-default 'terminal "alacritty")
  (mode:setq-mode 'reading 'terminal "foot")
  (is (string= "alacritty" (mode:mode-value 'terminal (mode:global-map))))
  (is (string= "alacritty" (mode:mode-value 'terminal 'desktop)))
  (is (string= "foot" (mode:mode-value 'terminal 'reading)))
  (mode:with-mode 'reading (is (string= "foot" (mode:mode-value 'terminal)))))

(test what-the-compositor-is-asked-for-follows-the-mode-in-force
  (forget-them)
  (mode:global-set-key "s-x" (lambda () nil))
  (mode:define-key 'reading "s-y" (lambda () nil))
  (is (member "s-x" (g:held (mode:chords-in-force)) :test #'string=))
  (is (not (member "s-y" (g:held (mode:chords-in-force)) :test #'string=)))
  (setf (mode:current-mode) 'reading)
  (is (member "s-y" (g:held (mode:chords-in-force)) :test #'string=))
  (is (member "s-x" (g:held (mode:chords-in-force)) :test #'string=))
  (forget-them))

(test a-chord-that-starts-another-waits-for-the-rest
  (forget-them)
  (let ((said nil))
    (mode:global-set-key "s-c s-r" (lambda () (push :ran said)))
    (is (eq :pending (mode:press "s-c")))
    (is (eq :taken (mode:press "s-r")))
    (is (equal '(:ran) said))
    (is (null (mode:pending)))
    (forget-them)))
