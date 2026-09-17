(in-package #:sill/graph)

(defvar *watchers* nil)

(defclass watcher (place)
  ((subject   :initarg :subject :reader   subject)
   (tells     :initarg :tells   :accessor tells)
   (name      :initarg :name    :reader   watcher-name :initform nil)
   (when      :initarg :when    :reader   tells-when   :initform :on-change)
   (every     :initarg :every   :reader   how-often    :initform nil)
   (was       :initform nil :accessor was)
   (telling   :initform nil :accessor telling)
   (again     :initform nil :accessor again)
   (tick      :initform nil :accessor tick-of)
   (gone      :initform nil :accessor gone)))

(defun %fire (w)
  (let* ((n (subject w))
         (now (value n)))
    (when (or (eq (tells-when w) :always) (not (same now (was w))))
      (setf (was w) now)
      (handler-case (funcall (tells w) n now)
        (error (c) (when *broke* (funcall *broke* c w)))))))

(defun %told (w)
  (loop
    (setf (again w) nil)
    (unless (gone w) (%fire w))
    (unless (again w) (return)))
  (setf (telling w) nil)
  (when (again w) (touch w)))

(defmethod touch ((w watcher))
  (cond ((gone w) w)
        ((cas-p (slot-value w 'telling) nil t)
         (later (lambda () (%told w)))
         w)
        (t (setf (again w) t) w)))

(defun watch (subject tells &key name (when :on-change) every)
  (let ((w (make-instance 'watcher :subject subject :tells tells
                                   :name name :when when :every every)))
    (setf (was w) (value subject))
    (depend w subject)
    (when every
      (setf (tick-of w) (repeat every (lambda () (touch subject)))))
    (sb-ext:atomic-update *watchers* (lambda (had) (cons w had)))
    w))

(defun unwatch (w)
  (when w
    (setf (gone w) t)
    (undepend w (subject w))
    (when (tick-of w) (cancel (tick-of w)))
    (sb-ext:atomic-update *watchers* (lambda (had) (remove w had))))
  nil)

(defun unwatch-all ()
  (dolist (each *watchers*) (unwatch each))
  (setf *watchers* nil))
