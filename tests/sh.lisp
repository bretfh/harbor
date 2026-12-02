(in-package #:harbor/test)

(def-suite sh :in all)
(in-suite sh)

(test what-a-program-said-comes-back-stripped
  (is (string= "hello" (sh "echo hello")))
  (is (string= "hello" (argv "echo" "hello")))
  (is (string= "" (sh "true")))
  (is (string= "" (sh "exit 7"))))

(test a-format-control-is-the-line
  (is (string= "7" (sh "echo ~d" 7))))

(test the-same-question-inside-the-moment-is-asked-once
  (let ((line (format nil "date +%s%N; sleep 0")))
    (let ((a (sh "~a" line))
          (b (sh "~a" line)))
      (is (string= a b)))))

(test a-question-asked-again-later-is-asked-again
  (let ((harbor/sh::*cache-seconds* 1/100)
        (line "date +%s%N"))
    (let ((a (sh "~a" line)))
      (sleep 0.05)
      (is (not (string= a (sh "~a" line)))))))

(test lines-and-words-drop-what-is-empty
  (is (equal '("a" "b") (lines (format nil "a~%~%b~%"))))
  (is (null (lines nil)))
  (is (equal '("a" "b") (words "  a   b ")))
  (is (equal '("a" "b") (words "a:b" #\:)))
  (is (string= "a" (first-line (format nil "a~%b")))))

(test a-number-is-found-wherever-it-sits
  (is (= 42 (number-in "cpu 42%")))
  (is (= 42 (number-in "42")))
  (is (= -3 (number-in "offset -3 ms")))
  (is (= 0.35 (number-in "Volume: 0.35")))
  (is (null (number-in "no digits here")))
  (is (null (number-in nil)))
  (is (null (number-in "1.2.3")))
  (is (null (number-in "v1.2.3-rc"))))

(test a-program-that-keeps-talking-moves-the-place-per-line
  (let* ((n (tail "for i in 1 2 3; do echo tick-$i; sleep 0.05; done; sleep 5"))
         (heard nil)
         (w (watch n (lambda (of now) (declare (ignore of)) (push now heard))
                   :when :always)))
    (loop :repeat 300 :until (>= (length heard) 3) :do (sleep 0.01))
    (unwatch w)
    (is (equal '("tick-1" "tick-2" "tick-3") (reverse heard)))
    (is (search "tick" (princ-to-string n)))
    (harbor/sh:close-tails)))

(test the-same-line-is-one-child
  (let ((a (tail "sleep 30")))
    (is (eq a (tail "sleep 30")))
    (harbor/sh:close-tails)))

(test what-a-child-must-not-inherit-is-not-in-what-it-is-given
  (let ((env (harbor/sh::%child-environment)))
    (is (notany (lambda (e) (eql 0 (search "CL_SOURCE_REGISTRY=" e))) env))
    (is (notany (lambda (e) (eql 0 (search "GUIX_ENVIRONMENT=" e))) env))))
