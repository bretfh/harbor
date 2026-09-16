(defpackage #:sill/wm
  (:use #:cl #:wayflan-client #:sill/wayland/protocol)
  (:import-from #:sill/wayland #:of)
  (:local-nicknames (#:g #:sill/graph) (#:ui #:sill/ui) (#:wl #:sill/wayland)
                    (#:xkb #:xkb))
  (:export
   #:layout #:tall #:wide #:full #:stacked #:layouts #:arrange #:share #:gaps
   #:area #:placed #:x-of #:y-of #:width-of #:height-of #:id-of #:clip-of
   #:stack-of
   #:bind #:unbind #:bound #:chords #:press #:pending
   #:windows #:outputs #:focused #:laying #:manager-of
   #:focus #:close-focused #:step-window #:hide #:show #:leave-session
   #:open-manager #:the-manager))
(in-package #:sill/wm)

(defclass layout ()
  ((share :initarg :share :accessor share :initform 1/2)
   (gaps  :initarg :gaps  :accessor gaps  :initform 0)))

(defclass tall (layout) ())
(defclass wide (layout) ())
(defclass full (layout) ())
(defclass stacked (layout) ())

(defun layouts ()
  (labels ((under (class)
             (closer-mop:ensure-finalized class)
             (cons class (mapcan #'under (closer-mop:class-direct-subclasses class)))))
    (remove (find-class 'layout) (under (find-class 'layout)))))

(defun layout (name)
  (let ((found (find (string-downcase (princ-to-string name)) (layouts)
                     :key (lambda (c) (string-downcase (symbol-name (class-name c))))
                     :test #'equal)))
    (when found (make-instance (class-name found)))))

(defclass area ()
  ((x      :initarg :x      :reader x-of      :initform 0)
   (y      :initarg :y      :reader y-of      :initform 0)
   (width  :initarg :width  :reader width-of  :initform 0)
   (height :initarg :height :reader height-of :initform 0)))

(defclass placed ()
  ((id     :initarg :id     :reader id-of)
   (x      :initarg :x      :reader x-of      :initform 0)
   (y      :initarg :y      :reader y-of      :initform 0)
   (width  :initarg :width  :reader width-of  :initform 0)
   (height :initarg :height :reader height-of :initform 0)
   (clip   :initarg :clip   :reader clip-of   :initform nil)
   (stack  :initarg :stack  :reader stack-of  :initform nil)))

(defmethod print-object ((p placed) stream)
  (print-unreadable-object (p stream :type t)
    (format stream "~a ~d,~d ~dx~d" (id-of p) (x-of p) (y-of p)
            (width-of p) (height-of p))))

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
          :collect (%at l id (x-of a) (y-of a) (width-of a) (height-of a)))))

(defmethod arrange ((l stacked) windows (a area))
  (loop :for id :in windows
        :collect (%at l id (x-of a) (y-of a) (width-of a) (height-of a))))

(defmethod arrange ((l full) windows (a area))
  (loop :for id :in windows
        :for first := t :then nil
        :when first
          :collect (%at l id (x-of a) (y-of a) (width-of a) (height-of a))))

(defmethod arrange ((l tall) windows (a area))
  (let ((n (length windows))
        (x (x-of a)) (y (y-of a)) (width (width-of a)) (height (height-of a)))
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
        (x (x-of a)) (y (y-of a)) (width (width-of a)) (height (height-of a)))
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
