(in-package #:harbor/test)

(def-suite graph :in all)
(in-suite graph)

(test a-cell-is-what-was-put-in-it
  (let ((v (make-cell 3)))
    (is (= 3 (value v)))
    (setf (value v) 4)
    (is (= 4 (value v)))))

(test what-is-worked-out-is-worked-out-once
  (let* ((runs 0)
         (v (make-cell 2))
         (d (make-derived (lambda () (incf runs) (* 10 (value v))))))
    (is (= 20 (value d)))
    (is (= 20 (value d)))
    (is (= 1 runs))
    (setf (value v) 3)
    (is (= 30 (value d)))
    (is (= 2 runs))))

(test nothing-declares-what-it-read
  (let* ((a (make-cell 1))
         (b (make-cell 100))
         (which (make-cell :a))
         (d (make-derived (lambda () (if (eq (value which) :a) (value a) (value b))))))
    (is (= 1 (value d)))
    (setf (value b) 200)
    (is (= 1 (value d)))
    (setf (value which) :b)
    (is (= 200 (value d)))
    (setf (value a) 5)
    (is (= 200 (value d)))))

(test an-answer-that-did-not-move-does-not-move-what-reads-it
  (let* ((runs 0)
         (second (make-cell 0))
         (hour (make-derived (lambda () (floor (value second) 3600))))
         (face (make-derived (lambda () (incf runs) (format nil "~2,'0d" (value hour))))))
    (is (string= "00" (value face)))
    (is (= 1 runs))
    (loop :for s :from 1 :to 60 :do (setf (value second) s) (value face))
    (is (= 1 runs))
    (setf (value second) 3600)
    (is (string= "01" (value face)))
    (is (= 2 runs))))

(test a-diamond-is-worked-out-once
  (let* ((runs 0)
         (a (make-cell 1))
         (l (make-derived (lambda () (* 2 (value a)))))
         (r (make-derived (lambda () (* 3 (value a)))))
         (both (make-derived (lambda () (incf runs) (+ (value l) (value r))))))
    (is (= 5 (value both)))
    (setf (value a) 2)
    (is (= 10 (value both)))
    (is (= 2 runs))))

(test one-that-threw-comes-back
  (let* ((g:*broke* nil)
         (blow (make-cell t))
         (d (make-derived (lambda () (if (value blow) (error "no") :fine)))))
    (is (null (value d)))
    (setf (value blow) nil)
    (is (eq :fine (value d)))))

(test a-watcher-hears-what-it-watches
  (let* ((heard nil)
         (v (make-cell 1))
         (d (make-derived (lambda () (* 2 (value v)))))
         (w (watch d (lambda (of now) (declare (ignore of)) (push now heard)))))
    (setf (value v) 2)
    (loop :repeat 200 :until heard :do (sleep 0.01))
    (is (equal '(4) heard))
    (setf (value v) 2)
    (sleep 0.1)
    (is (equal '(4) heard))
    (unwatch w)
    (setf (value v) 3)
    (sleep 0.1)
    (is (equal '(4) heard))))

(test a-tick-fires-at-the-rate-it-was-given
  (let ((ran 0))
    (let ((it (repeat 1/50 (lambda () (incf ran)))))
      (sleep 1)
      (cancel it))
    (is (> ran 20))))

(test a-name-reaches-the-place-it-was-given-to
  (let ((c (make-cell 7)))
    (name-place 'a-test-place c)
    (is (eq c (place 'a-test-place)))
    (is (= 7 (value 'a-test-place)))
    (setf (value 'a-test-place) 8)
    (is (= 8 (value c)))))

(defvar *did* nil)

(test a-press-takes-a-function-a-form-or-a-place
  (let ((c (make-cell nil)))
    (setf *did* nil)
    (name-place 'a-test-flag c)
    (funcall (g:as-handler (lambda () (push :function *did*))))
    (funcall (g:as-handler '(push :form harbor/test::*did*)))
    (funcall (g:as-handler 'a-test-flag))
    (is (equal '(:form :function) *did*))
    (is (eq t (value c)))))

(test a-write-that-reaches-no-place-says-so
  (signals error (setf (value "not a place") 1))
  (signals error (setf (value 'no-such-reading) 1)))

(test a-watcher-prints-as-what-it-was-called
  (let* ((c (make-cell 1))
         (w (watch c (lambda (of now) (declare (ignore of now))) :name "a<-b")))
    (is (search "a<-b" (princ-to-string w)))
    (unwatch w)
    (is (search "stopped" (princ-to-string w)))))
