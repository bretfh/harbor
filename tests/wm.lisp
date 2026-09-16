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

(test a-chord-runs-what-was-bound-to-it
  (let ((said nil))
    (wm:bind "s-x" (lambda () (push :ran said)))
    (is (eq :taken (wm:press "s-x")))
    (is (equal '(:ran) said))
    (wm:unbind "s-x")
    (is (eq :unbound (wm:press "s-x")))))

(test a-chord-that-is-the-start-of-another-waits-for-the-rest
  (let ((said nil))
    (wm:bind "s-c s-r" (lambda () (push :ran said)))
    (is (eq :pending (wm:press "s-c")))
    (is (equal "s-c" (ui:spelled (wm:pending))))
    (is (eq :taken (wm:press "s-r")))
    (is (equal '(:ran) said))
    (is (null (wm:pending)))
    (wm:unbind "s-c s-r")))

(test what-the-compositor-is-asked-for-is-what-was-bound
  (wm:bind "s-Return" (lambda () nil))
  (is (member "s-RET" (wm:chords) :test #'string=))
  (wm:unbind "s-RET")
  (is (not (member "s-RET" (wm:chords) :test #'string=))))
