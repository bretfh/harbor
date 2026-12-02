(in-package #:harbor/test)

(def-suite mode :in all)
(in-suite mode)

(define-mode desktop (mode))
(define-mode reading (desktop))

(defun forget-them ()
  (setf (current-mode) nil)
  (dolist (each '("s-x" "s-y" "s-z" "s-c s-r" "s-x b" "F6" "TAB"))
    (dolist (m (list (global-map) 'desktop 'reading))
      (undefine-key m each))))

(test what-a-chord-does-globally-it-does-in-every-mode
  (forget-them)
  (let ((did nil))
    (global-set-key "s-x" (lambda () (push :global did)))
    (with-mode 'reading
      (is (eq :taken (press "s-x"))))
    (is (equal '(:global) did))
    (forget-them)))

(test a-mode-says-what-it-says-and-inherits-the-rest
  (forget-them)
  (let ((did nil))
    (global-set-key "s-x" (lambda () (push :global did)))
    (global-set-key "s-y" (lambda () (push :also-global did)))
    (define-key 'reading "s-x" (lambda () (push :reading did)))
    (with-mode 'reading
      (press "s-x")
      (press "s-y"))
    (is (equal '(:also-global :reading) did))
    (forget-them)))

(test what-a-mode-was-derived-from-is-looked-in-next
  (forget-them)
  (let ((did nil))
    (define-key 'desktop "s-z" (lambda () (push :desktop did)))
    (with-mode 'reading (press "s-z"))
    (is (equal '(:desktop) did))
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

(test typing-keys-are-taken-from-other-windows-only-after-a-prefix
  (forget-them)
  (global-set-key "s-x b" (lambda () nil))
  (global-set-key "F6" (lambda () nil))
  (define-key 'reading "TAB" (lambda () nil))
  (setf (current-mode) 'reading)
  (is (member "F6" (chords-to-grab) :test #'string=))
  (is (member "s-x" (chords-to-grab) :test #'string=))
  (is (not (member "TAB" (chords-to-grab) :test #'string=)))
  (is (not (member "s-x b" (chords-to-grab) :test #'string=)))
  (press "s-x")
  (is (member "s-x b" (chords-to-grab) :test #'string=))
  (press "b")
  (is (not (member "TAB" (chords-to-grab) :test #'string=)))
  (is (not (member "s-x b" (chords-to-grab) :test #'string=)))
  (forget-them))

(test the-mode-is-the-one-the-focused-surface-declares
  (forget-them)
  (setf (surface-mode "chooser") 'reading)
  (setf (current-mode) 'desktop)
  (is (eq (mode-named 'reading) (settle "chooser")))
  (is (eq (global-map) (settle nil)))
  (is (eq (global-map) (settle "somewhere-else")))
  (define-key 'reading "C-a" (lambda () nil))
  (setf (current-mode) 'reading)
  (is (not (member "C-a" (chords-to-grab) :test #'string=)))
  (undefine-key 'reading "C-a")
  (forget-them))

(test a-chord-that-starts-another-waits-for-the-rest
  (forget-them)
  (let ((did nil))
    (global-set-key "s-c s-r" (lambda () (push :ran did)))
    (is (eq :pending (press "s-c")))
    (is (string= "s-c" (pending)))
    (is (eq :taken (press "s-r")))
    (is (equal '(:ran) did))
    (is (null (pending)))
    (forget-them)))

(test a-keysym-spells-one-way-and-reads-back-the-other
  (is (string= "RET" (mode:spelled (mode:chord "Return"))))
  (is (string= "RET" (mode:spelled (mode:chord "KP_Enter"))))
  (is (string= "Return" (mode:keysym-name "RET")))
  (is (string= "Escape" (mode:spelled (mode:chord "Esc"))))
  (is (string= "Escape" (mode:keysym-name "Escape")))
  (is (string= "XF86AudioPlay" (mode:keysym-name "XF86AudioPlay"))))
