(in-package #:sill/test)

(def-suite wm :in all)
(in-suite wm)

(defun boxes (l ids &key (x 0) (y 0) (width 100) (height 100))
  (mapcar (lambda (p) (list (wm:id-of p) (wm:x-of p) (wm:y-of p)
                            (wm:width-of p) (wm:height-of p)))
          (wm:arrange l ids (wm:area :x x :y y :width width :height height))))

(test one-window-takes-the-whole-area
  (is (equal '((1 0 0 100 100)) (boxes (make-instance 'wm:tall) '(1)))))

(test tall-gives-the-first-a-column-and-stacks-the-rest
  (is (equal '((1 0 0 50 100) (2 50 0 50 50) (3 50 50 50 50))
             (boxes (make-instance 'wm:tall) '(1 2 3)))))

(test wide-gives-the-first-a-row-and-lines-the-rest-up
  (is (equal '((1 0 0 100 50) (2 0 50 50 50) (3 50 50 50 50))
             (boxes (make-instance 'wm:wide) '(1 2 3)))))

(test full-shows-one-and-hides-the-others
  (is (equal '((1 0 0 100 100)) (boxes (make-instance 'wm:full) '(1 2 3)))))

(test what-is-laid-out-starts-where-the-area-does
  (is (equal '((1 101 0 1179 720))
             (boxes (make-instance 'wm:tall) '(1)
                    :x 101 :y 0 :width 1179 :height 720))))

(test gaps-come-out-of-every-side
  (is (equal '((1 4 4 92 92))
             (boxes (make-instance 'wm:tall :gaps 4) '(1)))))

(test a-layout-is-a-class-and-a-config-can-add-one
  (is (member 'wm:tall (mapcar #'class-name (wm:layouts))))
  (is (typep (wm:layout "wide") 'wm:wide))
  (is (null (wm:layout "no-such-layout"))))
