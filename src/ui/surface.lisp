(in-package #:sill/ui)

(defvar *surfaces* nil)

(defclass role () ())

(defclass bar (role) ())
(defclass panel (role) ())
(defclass overlay (role) ())
(defclass background (role) ())
(defclass toplevel (role) ())
(defclass tile (role) ())

(defgeneric shows (role)
  (:method ((r role)) :always)
  (:method ((r panel)) :when-asked)
  (:method ((r overlay)) :when-asked))

(defclass placing ()
  ((edges   :initarg :edges   :reader edges-of   :initform nil)
   (width   :initarg :width   :reader width-of   :initform 0)
   (height  :initarg :height  :reader height-of  :initform 0)
   (reserve :initarg :reserve :reader reserve-of :initform 0)
   (margin  :initarg :margin  :reader margin-of  :initform '(0 0 0 0))))

(defmethod print-object ((p placing) stream)
  (print-unreadable-object (p stream :type t)
    (format stream "~{~(~a~)~^ ~} ~dx~d" (edges-of p) (width-of p) (height-of p))))

(defun placing (&key edges (width 0) (height 0) (reserve 0) (margin '(0 0 0 0)))
  (make-instance 'placing :edges edges :width width :height height
                          :reserve reserve :margin margin))

(defun inset (&key (top 0) (right 0) (bottom 0) (left 0))
  (list top right bottom left))

(defgeneric anchor (role width height)
  (:method ((r role) width height)
    (placing :edges '(:top :left) :width width :height height))
  (:method ((r bar) width height)
    (declare (ignore height))
    (placing :edges '(:top :left :bottom) :width width :height 0 :reserve width))
  (:method ((r background) width height)
    (declare (ignore width height))
    (placing :edges '(:top :left :bottom :right)))
  (:method ((r overlay) width height)
    (placing :edges '(:top :right) :width width :height height
             :margin (inset :top 8 :right 8)))
  (:method ((r panel) width height)
    (placing :edges '(:top :left) :width width :height height
             :margin (inset :top 8 :left 8)))
  (:method ((r toplevel) width height)
    (declare (ignore width height))
    (placing))
  (:method ((r tile) width height)
    (declare (ignore width height))
    (placing)))

(defclass surface ()
  ((name   :initarg :name   :reader name)
   (role   :initarg :role   :accessor role)
   (builds :initarg :builds :reader builds)
   (shown  :reader shown)
   (size   :reader size)
   (tree   :reader tree)
   (where  :reader where)))

(defmethod print-object ((s surface) stream)
  (print-unreadable-object (s stream :type t)
    (format stream "~a ~(~a~)~:[~; shown~]" (name s)
            (class-name (class-of (role s))) (held (shown s)))))

(defmethod initialize-instance :after ((s surface) &key (starts :as-the-role-says))
  (setf (slot-value s 'shown)
        (g:value (ecase starts
                   (:up t)
                   (:down nil)
                   (:as-the-role-says (eq :always (shows (role s)))))))
  (setf (slot-value s 'size) (g:value nil))
  (setf (slot-value s 'tree) (g:derived (lambda () (funcall (builds s)))))
  (setf (slot-value s 'where)
        (g:derived (lambda ()
                     (let ((said (held (size s))))
                       (anchor (role s)
                               (or (getf said :width) 0)
                               (or (getf said :height) 0)))))))

(defun surfaces () (reverse *surfaces*))

(defun surface (name)
  (find (princ-to-string name) *surfaces* :key #'name :test #'string=))

(defgeneric declared (surface)
  (:method (surface) (declare (ignore surface)) nil))

(defgeneric forgotten (surface)
  (:method (surface) (declare (ignore surface)) nil))

(defun make-surface (name builds &key (as 'panel) (starts :as-the-role-says))
  (let* ((name (princ-to-string name))
         (had (surface name))
         (s (make-instance 'surface :name name :role (make-instance as)
                                    :builds builds :starts starts)))
    (when had (forget-surface name))
    (push s *surfaces*)
    (declared s)
    s))

(defun forget-surface (name)
  (let ((s (surface (princ-to-string name))))
    (when s
      (forgotten s)
      (setf *surfaces* (remove s *surfaces*)))
    name))

(defmacro defsurface (name options &body body)
  `(make-surface ,(string-downcase (string name)) (lambda () ,@body)
                 ,@options :starts :as-the-role-says))
