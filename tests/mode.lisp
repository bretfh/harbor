(in-package #:sill/test)

(def-suite mode :in all)
(in-suite mode)

(define-mode desktop (mode))
(define-mode reading (desktop))

(defun forget-them ()
  (setf (current-mode) nil)
  (dolist (each '("s-x" "s-y" "s-z" "s-c s-r"))
    (dolist (m (list (global-map) 'desktop 'reading))
      (undefine-key m each))))

(test what-a-chord-does-globally-it-does-in-every-mode
  (forget-them)
  (let ((said nil))
    (global-set-key "s-x" (lambda () (push :global said)))
    (with-mode 'reading
      (is (eq :taken (press "s-x"))))
    (is (equal '(:global) said))
    (forget-them)))

(test a-mode-says-what-it-says-and-inherits-the-rest
  (forget-them)
  (let ((said nil))
    (global-set-key "s-x" (lambda () (push :global said)))
    (global-set-key "s-y" (lambda () (push :also-global said)))
    (define-key 'reading "s-x" (lambda () (push :reading said)))
    (with-mode 'reading
      (press "s-x")
      (press "s-y"))
    (is (equal '(:also-global :reading) said))
    (forget-them)))

(test what-a-mode-was-derived-from-is-looked-in-next
  (forget-them)
  (let ((said nil))
    (define-key 'desktop "s-z" (lambda () (push :desktop said)))
    (with-mode 'reading (press "s-z"))
    (is (equal '(:desktop) said))
    (with-mode (global-map) (is (eq :unbound (press "s-z"))))
    (forget-them)))

(test a-chord-can-be-bound-to-a-form
  (forget-them)
  (let ((c (make-cell nil)))
    (name-place 'a-bound-place c)
    (global-set-key "s-x" '(setf (value 'a-bound-place) :pressed))
    (press "s-x")
    (is (eq :pressed (value c)))
    (forget-them)))

(test a-value-is-looked-for-the-same-way
  (setq-default 'terminal "alacritty")
  (setq-mode 'reading 'terminal "foot")
  (is (string= "alacritty" (mode-value 'terminal (global-map))))
  (is (string= "alacritty" (mode-value 'terminal 'desktop)))
  (is (string= "foot" (mode-value 'terminal 'reading)))
  (with-mode 'reading (is (string= "foot" (mode-value 'terminal)))))

(test what-the-compositor-is-asked-for-follows-the-mode-in-force
  (forget-them)
  (global-set-key "s-x" (lambda () nil))
  (define-key 'reading "s-y" (lambda () nil))
  (is (member "s-x" (chords-in-force) :test #'string=))
  (is (not (member "s-y" (chords-in-force) :test #'string=)))
  (setf (current-mode) 'reading)
  (is (member "s-y" (chords-in-force) :test #'string=))
  (is (member "s-x" (chords-in-force) :test #'string=))
  (forget-them))

(test a-chord-that-starts-another-waits-for-the-rest
  (forget-them)
  (let ((said nil))
    (global-set-key "s-c s-r" (lambda () (push :ran said)))
    (is (eq :pending (press "s-c")))
    (is (string= "s-c" (pending)))
    (is (eq :taken (press "s-r")))
    (is (equal '(:ran) said))
    (is (null (pending)))
    (forget-them)))

(test a-keysym-spells-one-way-and-reads-back-the-other
  (is (string= "RET" (mode:spelled (mode:chord "Return"))))
  (is (string= "RET" (mode:spelled (mode:chord "KP_Enter"))))
  (is (string= "Return" (mode:keysym-name "RET")))
  (is (string= "Escape" (mode:spelled (mode:chord "Esc"))))
  (is (string= "Escape" (mode:keysym-name "Escape")))
  (is (string= "XF86AudioPlay" (mode:keysym-name "XF86AudioPlay"))))
