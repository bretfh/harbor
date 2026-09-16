(in-package #:sill/test)

(def-suite dev :in all)
(in-suite dev)

(defvar *made-up* 1)

(dev:defdevice probe :describes "a device this machine cannot possibly have")

(dev:defdriver probe (:needs "no-such-program-anywhere")
  (count :reads 0))

(dev:defdriver probe ()
  (count :reads *made-up*
         :writes (lambda (said) (setf *made-up* said))))

(test the-way-this-machine-has-is-the-one-that-answers
  (let ((d (dev:device "probe")))
    (is (not (null d)))
    (is (null (dev:needs d)))
    (setf *made-up* 7)
    (is (= 7 (g:held (dev:probe-count))))))

(test a-reading-is-worked-out-once-until-the-device-is-stirred
  (let ((d (dev:device "probe")))
    (setf *made-up* 1)
    (g:touch (dev:stirred d))
    (is (= 1 (g:held (dev:probe-count))))
    (setf *made-up* 2)
    (is (= 1 (g:held (dev:probe-count))))
    (g:touch (dev:stirred d))
    (is (= 2 (g:held (dev:probe-count))))))

(test writing-a-reading-reaches-the-machine-and-stirs-it
  (dev:device "probe")
  (setf (g:held (dev:probe-count)) 99)
  (is (= 99 *made-up*))
  (is (= 99 (g:held (dev:probe-count)))))

(test a-widget-bound-to-a-reading-is-rebuilt-when-it-moves
  (let* ((d (dev:device "probe"))
         (runs 0)
         (s (ui:make-surface "meter"
                             (lambda ()
                               (incf runs)
                               (ui:label (format nil "~d" (g:held (dev:probe-count)))))
                             :as 'ui:panel)))
    (setf *made-up* 4)
    (g:touch (dev:stirred d))
    (is (string= "4" (ui:content (g:held (ui:tree s)))))
    (let ((had runs))
      (g:touch (dev:stirred d))
      (g:held (ui:tree s))
      (is (= had runs)))
    (ui:forget-surface "meter")))

(test what-the-machine-says-is-what-a-reading-says
  (let ((hour (g:held (dev:clock-hour))))
    (is (= 2 (length hour)))
    (is (every #'digit-char-p hour))
    (is (<= 0 (g:held (dev:sys-ram)) 100))))

(test a-line-that-keeps-talking-stirs-what-heard-it
  (let* ((n (sh:streaming "for i in 1 2 3; do echo tick-$i; sleep 0.05; done; sleep 5"))
         (said nil)
         (w (g:watch n (lambda (of now) (declare (ignore of)) (push now said))
                     :when :always)))
    (loop :repeat 300 :until (>= (length said) 3) :do (sleep 0.01))
    (g:unwatch w)
    (is (equal '("tick-1" "tick-2" "tick-3") (reverse said)))
    (sh:forget-all)))
