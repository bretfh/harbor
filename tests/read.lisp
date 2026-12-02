(in-package #:harbor/test)

(def-suite read :in all)
(in-suite read)

(test a-query-matches-in-order-and-scores-the-tight-one-first
  (is (score "fx" "firefox"))
  (is (null (score "xf" "firefox")))
  (is (null (score "abc" "ab")))
  (is (> (score "fire" "firefox") (score "fire" "a fire escape")))
  (is (equal '("firefox") (matches "ffx" '("firefox" "flux") #'identity)))
  (is (equal '("one" "two") (matches "" '("one" "two") #'identity))))

(test a-word-start-beats-a-letter-in-the-middle
  (let ((all (matches "gc" '("google-chrome" "logical-cat") #'identity)))
    (is (string= "google-chrome" (first all)))))

(test typing-filters-and-choosing-answers-what-was-chosen
  (let ((got nil))
    (read-from "Pick: " '("alpha" "beta" "gamma")
               :on-choose (lambda (x) (setf got x)))
    (is (readingp))
    (is (equal '("alpha" "beta" "gamma") (read-candidates)))
    (read-insert "g")
    (is (string= "g" (read-query)))
    (is (equal (list "gamma") (read-candidates)))
    (is (string= "gamma" (read-chosen)))
    (read-accept)
    (is (string= "gamma" got))
    (is (not (readingp)))))

(test moving-down-and-up-wraps
  (read-from "Pick: " '("a" "b" "c") :on-choose #'identity)
  (is (string= "a" (read-chosen)))
  (read-next) (is (string= "b" (read-chosen)))
  (read-previous) (read-previous) (is (string= "c" (read-chosen)))
  (read-cancel)
  (is (not (readingp))))

(test cancelling-says-so-and-chooses-nothing
  (let ((chose nil) (cancelled nil))
    (read-from "Pick: " '("a") :on-choose (lambda (x) (setf chose x))
                               :on-cancel (lambda () (setf cancelled t)))
    (read-cancel)
    (is (null chose))
    (is (eq t cancelled))))

(test the-query-edits-the-way-a-line-does
  (read-from "> " '() :on-choose #'identity)
  (read-insert "hello world")
  (is (string= "hello world" (read-query)))
  (is (= 11 (read-point)))
  (read-kill-word)
  (is (string= "hello " (read-query)))
  (read-beginning)
  (is (= 0 (read-point)))
  (read-insert "say ")
  (is (string= "say hello " (read-query)))
  (read-end) (read-delete-backward)
  (is (string= "say hello" (read-query)))
  (read-beginning) (read-delete-forward)
  (is (string= "ay hello" (read-query)))
  (read-clear)
  (is (string= "" (read-query)))
  (read-cancel))

(test a-key-bound-to-nothing-types-itself-while-a-prompt-is-up
  (read-from "> " '() :on-choose #'identity)
  (is (eq :taken (mode:press "h")))
  (is (eq :taken (mode:press "i")))
  (is (eq :taken (mode:press "SPC")))
  (is (string= "hi " (read-query)))

  (is (eq :taken (mode:press "C-u")))
  (is (string= "" (read-query)))
  (mode:press "C-g")
  (is (not (readingp)))

  (is (eq :unbound (mode:press "h"))))

(test the-mode-in-force-while-reading-keeps-every-global-chord
  (let ((rang nil))
    (global-set-key "s-8" (lambda () (setf rang t)))
    (read-from "> " '() :on-choose #'identity)
    (is (typep (current-mode) 'harbor/read::reading))
    (is (eq :taken (mode:press "s-8")))
    (is (eq t rang))
    (read-cancel)
    (global-unset-key "s-8")))

(test the-chosen-row-is-one-of-the-rows-it-shows
  (read-from "> " (loop :for i :from 0 :below 50 :collect (format nil "item-~2,'0d" i))
             :on-choose #'identity)
  (dolist (at '(0 7 25 49))
    (setf (g:value (harbor/read::index (harbor/read::%now))) at)
    (multiple-value-bind (start rows)
        (harbor/read::%around (read-candidates) at)
      (is (<= start at (+ start (1- (length rows)))))
      (is (<= (length rows) harbor/read::+rows+))
      (is (string= (nth at (read-candidates)) (nth (- at start) rows)))))
  (read-cancel))

(test the-list-is-a-place-so-it-moves-under-the-prompt
  (let ((c (make-cell '("one" "two"))))
    (name-place 'a-live-list c)
    (read-from "> " 'a-live-list :on-choose #'identity)
    (is (equal '("one" "two") (read-candidates)))
    (setf (value c) '("one" "two" "three"))
    (is (equal '("one" "two" "three") (read-candidates)))
    (read-insert "t")
    (is (equal '("two" "three") (read-candidates)))
    (read-cancel)))

(test the-prompt-is-a-surface-that-holds-the-keyboard
  (read-from "> " '("a") :on-choose #'identity)
  (let ((s (surface "read")))
    (is (not (null s)))
    (is (visiblep s))
    (is (ui:keyboardp s))
    (setf (value (size s)) (list :width 400 :height 200))
    (is (eq t (ui:anchor-keyboard (value (where s)))))
    (read-cancel)
    (is (null (visiblep s))))
  (forget-surface "read"))

(test a-popup-steps-over-what-it-cannot-choose-and-runs-what-it-chose
  (let ((ran nil))
    (popup "probe" (list (cons "One" (lambda () (push :one ran)))
                         :separator
                         (cons "Off" nil)
                         (cons "Two" (lambda () (push :two ran)))))
    (unwind-protect
         (progn
           (is (popup-open-p "probe"))
           (popup-next)
           (is (= 0 (popup-index)))
           (popup-next)
           (is (= 3 (popup-index)))
           (popup-next)
           (is (= 0 (popup-index)))
           (popup-previous)
           (popup-choose)
           (is (equal '(:two) ran))
           (is (not (popup-open-p))))
      (popup-close))))
