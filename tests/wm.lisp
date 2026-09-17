(in-package #:sill/test)

(def-suite wm :in all)
(in-suite wm)

(defun boxes (l ids &key (x 0) (y 0) (width 100) (height 100))
  (mapcar (lambda (p) (list (id p) (x p) (y p) (width p) (height p)))
          (arrange l ids (area :x x :y y :width width :height height))))

(test one-window-takes-the-whole-area
  (is (equal '((1 0 0 100 100)) (boxes (tall) '(1)))))

(test tall-gives-the-first-a-column-and-stacks-the-rest
  (is (equal '((1 0 0 50 100) (2 50 0 50 50) (3 50 50 50 50))
             (boxes (tall) '(1 2 3)))))

(test wide-gives-the-first-a-row-and-lines-the-rest-up
  (is (equal '((1 0 0 100 50) (2 0 50 50 50) (3 50 50 50 50))
             (boxes (wide) '(1 2 3)))))

(test full-shows-one-and-hides-the-others
  (is (equal '((1 0 0 100 100)) (boxes (full) '(1 2 3)))))

(test what-is-laid-out-starts-where-the-area-does
  (is (equal '((1 101 0 1179 720))
             (boxes (tall) '(1) :x 101 :y 0 :width 1179 :height 720))))

(test gaps-come-out-of-every-side
  (is (equal '((1 4 4 92 92)) (boxes (tall :gaps 4) '(1)))))

(test a-share-says-how-much-the-first-one-gets
  (is (equal '((1 0 0 67 100) (2 67 0 33 100))
             (boxes (tall :share 2/3) '(1 2)))))

(test a-layout-is-a-class-and-a-config-can-add-one
  (let ((l (make-instance 'halves)))
    (is (equal '((1 0 0 50 100) (2 0 0 50 100)) (boxes l '(1 2))))))

(defclass halves (layout) ())

(defmethod arrange ((l halves) ids (a area))
  (loop :for each :in ids
        :collect (placed each :x (x a) :y (y a)
                              :width (round (width a) 2) :height (height a))))

(test the-layout-in-force-is-a-place-a-chord-can-write
  (let ((was (layout)))
    (setf (layout) (wide :gaps 2))
    (is (typep (layout) 'wide))
    (is (= 2 (gaps (layout))))
    (setf (layout) was)))
