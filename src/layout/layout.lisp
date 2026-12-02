(defpackage #:harbor/layout
  (:use #:cl)
  (:local-nicknames (#:g #:harbor/graph))
  (:export
   #:layout #:layout-share #:layout-gaps #:arrange
   #:area #:area-x #:area-y #:area-width #:area-height
   #:placed #:placed-window #:placed-x #:placed-y #:placed-width #:placed-height
   #:placed-clip #:placed-stacking
   #:tall #:wide #:full #:stacked))
(in-package #:harbor/layout)

(defclass layout ()
  ((share :initarg :share :accessor layout-share :initform 1/2)
   (gaps  :initarg :gaps  :accessor layout-gaps  :initform 0)))

(defclass area ()
  ((x      :initarg :x      :reader area-x      :initform 0)
   (y      :initarg :y      :reader area-y      :initform 0)
   (width  :initarg :width  :reader area-width  :initform 0)
   (height :initarg :height :reader area-height :initform 0)))

(defclass placed ()
  ((window :initarg :window :reader placed-window)
   (x      :initarg :x      :reader placed-x      :initform 0)
   (y      :initarg :y      :reader placed-y      :initform 0)
   (width  :initarg :width  :reader placed-width  :initform 0)
   (height :initarg :height :reader placed-height :initform 0)
   (clip   :initarg :clip   :reader placed-clip   :initform nil)
   (stack  :initarg :stack  :reader placed-stacking :initform nil)))

(defmethod print-object ((a area) stream)
  (print-unreadable-object (a stream :type t)
    (format stream "~d,~d ~dx~d" (area-x a) (area-y a)
            (area-width a) (area-height a))))

(defmethod print-object ((p placed) stream)
  (print-unreadable-object (p stream :type t)
    (format stream "~a ~d,~d ~dx~d" (placed-window p) (placed-x p) (placed-y p)
            (placed-width p) (placed-height p))))

(defun area (&key (x 0) (y 0) (width 0) (height 0))
  (make-instance 'area :x x :y y :width width :height height))

(defun placed (window &key (x 0) (y 0) (width 0) (height 0) clip stack)
  (make-instance 'placed :window window :x x :y y :width width :height height
                         :clip clip :stack stack))

(defgeneric arrange (layout windows area))
