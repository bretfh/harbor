(in-package #:harbor/layout)

(defclass tall (layout) ())
(defclass wide (layout) ())
(defclass full (layout) ())
(defclass stacked (layout) ())

(defun tall (&rest args) (apply #'make-instance 'tall args))
(defun wide (&rest args) (apply #'make-instance 'wide args))
(defun full (&rest args) (apply #'make-instance 'full args))
(defun stacked (&rest args) (apply #'make-instance 'stacked args))

(defun %at (l window x y width height)
  (let ((gaps (layout-gaps l)))
    (placed window :x (+ x gaps) :y (+ y gaps)
               :width (max 1 (- width (* 2 gaps)))
               :height (max 1 (- height (* 2 gaps))))))

(defmethod arrange ((l layout) windows (a area))
  (loop :for window :in windows
        :collect (%at l window (area-x a) (area-y a) (area-width a) (area-height a))))

(defmethod arrange ((l stacked) windows (a area))
  (loop :for window :in windows
        :collect (%at l window (area-x a) (area-y a) (area-width a) (area-height a))))

(defmethod arrange ((l full) windows (a area))
  (loop :for window :in windows
        :for first := t :then nil
        :when first
          :collect (%at l window (area-x a) (area-y a)
                        (area-width a) (area-height a))))

(defmethod arrange ((l tall) windows (a area))
  (let ((n (length windows))
        (x (area-x a)) (y (area-y a))
        (width (area-width a)) (height (area-height a)))
    (cond ((zerop n) nil)
          ((= n 1) (list (%at l (first windows) x y width height)))
          (t (let* ((main (max 1 (round (* width (layout-share l)))))
                    (rest (max 1 (- width main)))
                    (each (max 1 (floor height (1- n)))))
               (cons (%at l (first windows) x y main height)
                     (loop :for window :in (cdr windows)
                           :for i :from 0
                           :collect (%at l window (+ x main) (+ y (* i each)) rest
                                         (if (= i (- n 2))
                                             (- height (* i each))
                                             each)))))))))

(defmethod arrange ((l wide) windows (a area))
  (let ((n (length windows))
        (x (area-x a)) (y (area-y a))
        (width (area-width a)) (height (area-height a)))
    (cond ((zerop n) nil)
          ((= n 1) (list (%at l (first windows) x y width height)))
          (t (let* ((main (max 1 (round (* height (layout-share l)))))
                    (rest (max 1 (- height main)))
                    (each (max 1 (floor width (1- n)))))
               (cons (%at l (first windows) x y width main)
                     (loop :for window :in (cdr windows)
                           :for i :from 0
                           :collect (%at l window (+ x (* i each)) (+ y main)
                                         (if (= i (- n 2))
                                             (- width (* i each))
                                             each)
                                         rest))))))))
