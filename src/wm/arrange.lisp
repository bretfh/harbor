(defpackage #:sill/wm
  (:use #:cl #:wayflan-client #:sill/wayland/protocol)
  (:import-from #:sill/wayland #:of)
  (:import-from #:sill/ui #:width #:height)
  (:local-nicknames (#:g #:sill/graph) (#:ui #:sill/ui) (#:wl #:sill/wayland)
                    (#:mode #:sill/mode) (#:xkb #:xkb))
  (:export
   #:layout #:tall #:wide #:full #:stacked #:arrange #:share #:gaps
   #:area #:placed #:x #:y #:width #:height #:id #:clip #:stacking
   #:windows #:outputs #:current-window
   #:window-focus #:window-close #:window-next #:window-previous
   #:window-hide #:window-show #:end-session
   #:open-manager))
(in-package #:sill/wm)

(defclass layout ()
  ((share :initarg :share :accessor share :initform 1/2)
   (gaps  :initarg :gaps  :accessor gaps  :initform 0)))

(defclass tall (layout) ())
(defclass wide (layout) ())
(defclass full (layout) ())
(defclass stacked (layout) ())

(defun tall (&rest args) (apply #'make-instance 'tall args))
(defun wide (&rest args) (apply #'make-instance 'wide args))
(defun full (&rest args) (apply #'make-instance 'full args))
(defun stacked (&rest args) (apply #'make-instance 'stacked args))

(defclass area ()
  ((x      :initarg :x      :reader x      :initform 0)
   (y      :initarg :y      :reader y      :initform 0)
   (width  :initarg :width  :reader width  :initform 0)
   (height :initarg :height :reader height :initform 0)))

(defclass placed ()
  ((id     :initarg :id     :reader id)
   (x      :initarg :x      :reader x      :initform 0)
   (y      :initarg :y      :reader y      :initform 0)
   (width  :initarg :width  :reader width  :initform 0)
   (height :initarg :height :reader height :initform 0)
   (clip   :initarg :clip   :reader clip   :initform nil)
   (stack  :initarg :stack  :reader stacking :initform nil)))

(defmethod print-object ((p placed) stream)
  (print-unreadable-object (p stream :type t)
    (format stream "~a ~d,~d ~dx~d" (id p) (x p) (y p) (width p) (height p))))

(defun area (&key (x 0) (y 0) (width 0) (height 0))
  (make-instance 'area :x x :y y :width width :height height))

(defun placed (id &key (x 0) (y 0) (width 0) (height 0) clip stack)
  (make-instance 'placed :id id :x x :y y :width width :height height
                         :clip clip :stack stack))

(defun %at (l id x y width height)
  (let ((g (gaps l)))
    (placed id :x (+ x g) :y (+ y g)
               :width (max 1 (- width (* 2 g)))
               :height (max 1 (- height (* 2 g))))))

(defgeneric arrange (layout windows area)
  (:method ((l layout) windows (a area))
    (loop :for id :in windows
          :collect (%at l id (x a) (y a) (width a) (height a)))))

(defmethod arrange ((l stacked) windows (a area))
  (loop :for id :in windows
        :collect (%at l id (x a) (y a) (width a) (height a))))

(defmethod arrange ((l full) windows (a area))
  (loop :for id :in windows
        :for first := t :then nil
        :when first
          :collect (%at l id (x a) (y a) (width a) (height a))))

(defmethod arrange ((l tall) windows (a area))
  (let ((n (length windows))
        (x (x a)) (y (y a)) (width (width a)) (height (height a)))
    (cond ((zerop n) nil)
          ((= n 1) (list (%at l (first windows) x y width height)))
          (t (let* ((main (max 1 (round (* width (share l)))))
                    (rest (max 1 (- width main)))
                    (each (max 1 (floor height (1- n)))))
               (cons (%at l (first windows) x y main height)
                     (loop :for id :in (cdr windows)
                           :for i :from 0
                           :collect (%at l id (+ x main) (+ y (* i each)) rest
                                         (if (= i (- n 2))
                                             (- height (* i each))
                                             each)))))))))

(defmethod arrange ((l wide) windows (a area))
  (let ((n (length windows))
        (x (x a)) (y (y a)) (width (width a)) (height (height a)))
    (cond ((zerop n) nil)
          ((= n 1) (list (%at l (first windows) x y width height)))
          (t (let* ((main (max 1 (round (* height (share l)))))
                    (rest (max 1 (- height main)))
                    (each (max 1 (floor width (1- n)))))
               (cons (%at l (first windows) x y width main)
                     (loop :for id :in (cdr windows)
                           :for i :from 0
                           :collect (%at l id (+ x (* i each)) (+ y main)
                                         (if (= i (- n 2))
                                             (- width (* i each))
                                             each)
                                         rest))))))))
