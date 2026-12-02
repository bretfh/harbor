(in-package #:harbor/user)

(defparameter +flight-seconds+ 0.28)

(defvar *shots* (make-hash-table :test 'eq :weakness :key :synchronized t))
(defvar *flight* (make-cell nil))
(defvar *flying* nil)

(defun shot-of (w) (gethash w *shots*))

(defun screen-rect ()
  (let ((out (first (outputs))))
    (if out
        (list (output-x out) (output-y out) (output-width out) (output-height out))
        (list 0 0 1280 800))))

(defun dock-target ()
  (destructuring-bind (x y width height) (screen-rect)
    (declare (ignore y))
    (let* ((s (surface "dock"))
           (size (and s (value (size s))))
           (dock-width (or (getf size :width) 400)))
      (list (+ x (round width 2) (round dock-width 2) -88) (- height 82) 72 44))))

(defun window-rect (w)
  (list (window-x w) (- (window-y w) (if (decorated-p w) +title-height+ 0))
        (window-width w) (+ (window-height w) (if (decorated-p w) +title-height+ 0))))

(defun smooth (v) (* v v (- 3 (* 2 v))))

(defun mix (from to v)
  (mapcar (lambda (a b) (round (+ a (* v (- b a))))) from to))

(defun land ()
  (when *flying* (cancel *flying*) (setf *flying* nil))
  (let ((f (value *flight*)))
    (setf (value *flight*) nil)
    (hide "flight")
    (when (and f (getf f :then)) (funcall (getf f :then)))))

(defun step-flight (began)
  (let* ((seconds (/ (- (get-internal-real-time) began) internal-time-units-per-second))
         (v (min 1 (/ seconds +flight-seconds+)))
         (f (value *flight*)))
    (if (or (null f) (>= v 1))
        (land)
        (let ((next (copy-list f)))
          (setf (getf next :at) v)
          (setf (value *flight*) next)))))

(defun fly (shot from to &optional then)
  (when (value *flight*) (land))
  (if (or (reduced-motion) (null shot))
      (when then (funcall then))
      (let ((began (get-internal-real-time)))
        (setf (value *flight*) (list :shot shot :from from :to to :at 0 :then then))
        (show "flight")
        (setf *flying* (repeat 1/60 (lambda () (step-flight began)))))))

(style ".flown" :object-fit "contain" :opacity "1")

(defsurface flight (:left 0 :top 0 :right 0 :bottom 0 :layer :overlay :passive t)
  (let ((f (value *flight*)))
    (if f
        (destructuring-bind (x y width height)
            (mix (getf f :from) (getf f :to) (smooth (getf f :at)))
          (stack (positioned (snapshot (getf f :shot) :class "flown")
                             :x x :y y :width (max 1 width) :height (max 1 height))))
        (gap))))

(defun minimize (w)
  (when w
    (let ((from (window-rect w)))
      (window-capture w (lambda (shot)
                          (later (lambda ()
                                   (when shot (setf (gethash w *shots*) shot))
                                   (window-minimize w)
                                   (fly shot from (dock-target)))))))))

(defun restore (w)
  (when w
    (let ((shot (shot-of w)))
      (fly shot (dock-target) (window-rect w) (lambda () (window-restore w))))))

(defparameter +arrival-seconds+ 0.4)
(defvar *arrival* (make-cell 1))
(defvar *awaiting* (list "menubar" "dock" "desktop"))

(defun arrived ()
  (if (reduced-motion)
      (progn (setf (value *arrival*) 0) (hide "arrival"))
      (let* ((began (get-internal-real-time))
             (tick nil))
        (setf tick (repeat 1/60
                           (lambda ()
                             (let ((v (min 1 (/ (/ (- (get-internal-real-time) began)
                                                   internal-time-units-per-second)
                                                +arrival-seconds+))))
                               (setf (value *arrival*) (- 1 (smooth v)))
                               (when (>= v 1)
                                 (cancel tick)
                                 (hide "arrival")))))))))

(add-hook *surface-up-hook*
          (lambda (name)
            (when (member name *awaiting* :test #'string=)
              (setf *awaiting* (remove name *awaiting* :test #'string=))
              (unless *awaiting* (arrived)))))

(defsurface arrival (:left 0 :top 0 :right 0 :bottom 0 :layer :overlay :passive t :visible t)
  (let ((hex (color :harbor)))
    (gap :expand 1
         :background-color (list (parse-integer hex :start 1 :end 3 :radix 16)
                                 (parse-integer hex :start 3 :end 5 :radix 16)
                                 (parse-integer hex :start 5 :end 7 :radix 16)
                                 (float (value *arrival*))))))
