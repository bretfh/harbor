(in-package #:harbor/test)

(def-suite dev :in all)
(in-suite dev)

(defvar *made-up* 1)

(defdevice probe :describes "a device this machine cannot possibly have")

(defdriver probe (:needs "no-such-program-anywhere")
  (count :reads 0))

(defdriver probe ()
  (count :reads *made-up*
         :writes (lambda (value) (setf *made-up* value)))
  (nothing :reads nil :else :instead))

(defparameter +a-variable+ "harbor-test-variable")

(sb-posix:setenv +a-variable+ "one" 1)

(test the-way-this-machine-has-is-the-one-that-answers
  (let ((d (device "probe")))
    (is (not (null d)))
    (is (null (dev:needs d)))
    (setf *made-up* 7)
    (is (= 7 (probe-count)))))

(test a-reading-that-answers-nothing-answers-what-it-said-instead
  (device "probe")
  (is (eq :instead (probe-nothing))))

(test a-reading-is-worked-out-once-until-the-device-moves-on
  (let ((d (device "probe")))
    (setf *made-up* 1)
    (touch (generation d))
    (is (= 1 (probe-count)))
    (setf *made-up* 2)
    (is (= 1 (probe-count)))
    (touch (generation d))
    (is (= 2 (probe-count)))))

(test writing-a-reading-reaches-the-machine-and-moves-it-on
  (device "probe")
  (setf (probe-count) 99)
  (is (= 99 *made-up*))
  (is (= 99 (probe-count))))

(test a-reading-answers-to-its-own-name
  (device "probe")
  (setf *made-up* 5)
  (touch (generation (device "probe")))
  (is (= 5 (value 'probe-count)))
  (step-value 'probe-count 3 :low 0 :high 100)
  (is (= 8 *made-up*)))

(test a-widget-bound-to-a-reading-is-rebuilt-when-it-moves
  (let* ((d (device "probe"))
         (runs 0)
         (s (create-surface "meter"
                            (lambda ()
                              (incf runs)
                              (label (format nil "~d" (probe-count))))
                            :top 8 :left 8)))
    (setf *made-up* 4)
    (touch (generation d))
    (is (string= "4" (text (value (tree s)))))
    (let ((had runs))
      (touch (generation d))
      (value (tree s))
      (is (= had runs)))
    (forget-surface "meter")))

(test a-writer-a-driver-ships-reaches-the-machine
  (let ((p (dev::reading "env" (string-upcase +a-variable+))))
    (is (not (null p)))
    (is (string= "one" (value p)))
    (setf (value p) "two")
    (is (string= "two" (uiop:getenv +a-variable+)))
    (is (string= "two" (value p)))))

(test what-the-machine-says-is-what-a-reading-says
  (let ((hour (clock-hour)))
    (is (= 2 (length hour)))
    (is (every #'digit-char-p hour))
    (is (<= 0 (sys-ram) 100))))

(defdriver probe ()
  (other :reads *made-up*))

(test a-write-moves-on-what-it-wrote-and-leaves-the-rest-alone
  (let ((d (device "probe")))
    (setf *made-up* 1)
    (touch (generation d))
    (is (= 1 (probe-count)))
    (is (= 1 (probe-other)))

    (setf (probe-count) 2)
    (is (= 2 (probe-count)))
    (is (= 1 (probe-other)))
    (touch (generation d))
    (is (= 2 (probe-other)))))
