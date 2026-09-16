(defpackage #:sill/graph
  (:use #:cl)
  (:export
   #:place #:value #:derived #:placep
   #:held #:had #:works #:takes #:touch #:same
   #:depend-on #:depend #:undepend #:stale-p #:pending-p #:live-p #:forget
   #:later #:repeat #:cancel #:stop-work
   #:watch #:unwatch #:watcher #:subject #:forget-all
   #:cas-p #:emptied #:note #:*to*
   #:*broke* #:*await-inline* #:*give-up-seconds* #:*retry-seconds* #:*brief-seconds*))
(in-package #:sill/graph)

(defvar *reading* nil)
(defvar *visiting* nil)
(defvar *visit* 0)
(defvar *revision* 0)
(defvar *broke* nil)
(defvar *await-inline* nil)
(defvar *retry-seconds* 5)
(defvar *give-up-seconds* 30)
(defvar *brief-seconds* 0.05)
(defparameter +unread+ '#:unread)

(defmacro cas-p (place old new &environment env)
  (multiple-value-bind (temps values old-var new-var cas-form read-form)
      (sb-ext:get-cas-expansion place env)
    (declare (ignore read-form))
    `(let* (,@(mapcar #'list temps values)
            (,old-var ,old)
            (,new-var ,new))
       (eq ,old-var ,cas-form))))

(defmacro emptied (place &environment env)
  (multiple-value-bind (temps values old new cas-form read-form)
      (sb-ext:get-cas-expansion place env)
    `(let* (,@(mapcar #'list temps values)
            (,new nil))
       (loop :for ,old := ,read-form
             :until (eq ,old ,cas-form)
             :finally (return ,old)))))

(defclass place ()
  ((dependents  :initform nil :accessor dependents)
   (depends-on  :initform nil :accessor depends-on)
   (mtime       :initform 0   :accessor mtime)
   (visited-at  :initform 0   :accessor visited-at)
   (verified-at :initform -1  :accessor verified-at)))

(defclass value (place)
  ((had :initarg :had :accessor had :initform nil)))

(defclass derived (place)
  ((recompute :initarg :works :accessor recompute :initform nil)
   (on-write  :initarg :takes :accessor on-write  :initform nil)
   (live      :initarg :live  :reader   live-p    :initform nil)
   (waits     :initform nil       :accessor waits-p)
   (cached    :initform +unread+  :accessor cached)
   (last-good :initform +unread+  :accessor last-good)
   (computing-thread :initform nil :accessor computing-thread)
   (claimed-at :initform nil :accessor claimed-at)
   (waiting    :initform nil :accessor waiting)
   (scheduled  :initform nil :accessor scheduled)))

(defun placep (x) (typep x 'place))

(defgeneric same (a b)
  (:method (a b) (equal a b))
  (:method ((a number) (b number)) (= a b))
  (:method ((a string) (b string)) (string= a b)))

(defgeneric works (d)
  (:method ((d derived))
    (let ((it (recompute d)))
      (and it (funcall it)))))

(defgeneric takes (d v)
  (:method ((d derived) v)
    (let ((it (on-write d)))
      (if it
          (funcall it v)
          (error "~s takes no writing." d)))))

(defgeneric held (x)
  (:method (x) x)
  (:method ((x value)) (%noted x (mtime x) (had x))))

(defgeneric (setf held) (v x)
  (:method (v x) (declare (ignore x)) v)
  (:method (v (x value)) (setf (had x) v) (touch x) v)
  (:method (v (x derived)) (takes x v) v))

(defgeneric touch (x))

(defun value (&optional had) (make-instance 'value :had had))

(defun derived (works &optional takes live)
  (make-instance 'derived :works works :takes takes :live live))

(defun depend (x on)
  (unless (eq x on)
    (sb-ext:atomic-update (slot-value on 'dependents)
                          (lambda (had) (if (member x had) had (cons x had))))))

(defun undepend (x on)
  (sb-ext:atomic-update (slot-value on 'dependents)
                        (lambda (had) (remove x had))))

(defun %noted (x at value)
  (when *reading* (push (cons x at) (cdr *reading*)))
  value)

(defun %moved-on (x)
  (sb-ext:atomic-update (slot-value x 'mtime) #'1+)
  (sb-ext:atomic-update *revision* #'1+)
  x)

(defun %seen (x epoch)
  (loop :for had := (visited-at x)
        :do (when (>= had epoch) (return nil))
            (when (cas-p (slot-value x 'visited-at) had epoch) (return t))))

(defmethod touch ((x place))
  (%moved-on x)
  (let ((epoch (or *visiting* (sb-ext:atomic-update *visit* #'1+))))
    (when (%seen x epoch)
      (let ((*visiting* epoch))
        (dolist (each (dependents x)) (touch each)))))
  x)

(defvar *to* *error-output*)

(defun note (control &rest args)
  (when *to*
    (format *to* "~&~a~%" (apply #'format nil control args))
    (force-output *to*))
  nil)
