(in-package #:harbor/test)

(def-suite layout :in all)
(in-suite layout)

(defun boxes (l ids &key (x 0) (y 0) (width 100) (height 100))
  (mapcar (lambda (p) (list (placed-window p) (placed-x p) (placed-y p)
                           (placed-width p) (placed-height p)))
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

(defmethod arrange ((l halves) windows (a area))
  (loop :for each :in windows
        :collect (placed each :x (area-x a) :y (area-y a)
                              :width (round (area-width a) 2)
                              :height (area-height a))))

(defun stripped (edges reserve &key (x 0) (y 0) (width 1280) (height 720))
  (let ((a (wm::%strip (area :x x :y y :width width :height height)
                       edges reserve)))
    (list (area-x a) (area-y a) (area-width a) (area-height a))))

(test a-bar-of-ours-takes-its-strip-out-of-the-area
  (is (equal '(36 0 1244 720) (stripped '(:top :left :bottom) 36)))
  (is (equal '(0 0 1244 720) (stripped '(:top :right :bottom) 36)))
  (is (equal '(0 24 1280 696) (stripped '(:top :left :right) 24)))
  (is (equal '(0 0 1280 696) (stripped '(:bottom :left :right) 24))))

(test a-surface-that-reserves-nothing-takes-nothing
  (is (equal '(0 0 1280 720) (stripped '(:top :left) 0)))
  (is (equal '(0 0 1280 720) (stripped '(:top :left :bottom :right) 0)))
  (is (equal '(0 0 1280 720) (stripped '(:top :left) 36))))

(test a-strip-comes-off-where-the-area-already-starts
  (is (equal '(1316 0 1244 720)
             (stripped '(:top :left :bottom) 36 :x 1280))))
