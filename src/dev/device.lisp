(defpackage #:sill/dev
  (:use #:cl)
  (:shadow #:read #:write)
  (:local-nicknames (#:g #:sill/graph) (#:sh #:sill/sh))
  (:export
   #:device #:defdevice #:defdriver #:devices #:device-class #:driver-for
   #:needs #:announces #:refreshes #:arguments #:rows
   #:reading #:readings #:stirred #:answered #:attend #:leave #:forget-all))
(in-package #:sill/dev)

(defvar *devices* (make-hash-table :test 'equal))
(defvar *attending* nil)

(defclass device ()
  ((name      :initarg :name      :reader name)
   (arguments :initarg :arguments :reader arguments :initform nil)
   (rows      :initform nil :accessor rows-of)
   (stirred   :initform (g:value 0) :reader stirred)
   (places    :initform (make-hash-table :test 'equal) :reader places)))

(defmethod print-object ((d device) stream)
  (print-unreadable-object (d stream :type t)
    (format stream "~a" (name d))))

(defgeneric needs (device) (:method ((d device)) nil))
(defgeneric announces (device) (:method ((d device)) nil))
(defgeneric refreshes (device) (:method ((d device)) nil))
(defgeneric rows (device) (:method ((d device)) nil))
(defgeneric read (device key) (:method ((d device) key) (declare (ignore key)) nil))
(defgeneric write (device key value)
  (:method ((d device) key value)
    (declare (ignore value))
    (error "~a answers ~(~a~), and takes no writing there." (name d) key)))
(defgeneric answered (device)
  (:method ((d device)) (mapcar #'first (rows-of d))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun %said (name) (string-downcase (princ-to-string name)))
  (defun %symbol (name)
    (intern (string-upcase (princ-to-string name)) :sill/dev))
  (defun %reader-name (device word)
    (intern (format nil "~a-~a" (string-upcase (princ-to-string device))
                    (string-upcase (princ-to-string word)))
            :sill/dev)))

(defun device-class (name)
  (let* ((s (find-symbol (string-upcase (princ-to-string name)) :sill/dev))
         (c (and s (find-class s nil))))
    (and c (subtypep c 'device) c)))

(defun devices ()
  (sort (mapcar (lambda (c) (%said (class-name c)))
                (sb-mop:class-direct-subclasses (find-class 'device)))
        #'string<))

(defun %prototype (class)
  (unless (sb-mop:class-finalized-p class) (sb-mop:finalize-inheritance class))
  (sb-mop:class-prototype class))

(defun %kind (d)
  (find-if (lambda (c)
             (member (find-class 'device) (sb-mop:class-direct-superclasses c)))
           (sb-mop:class-precedence-list (class-of d))))

(defun %ways (kind) (reverse (sb-mop:class-direct-subclasses kind)))

(defun driver-for (class)
  (and class
       (find-if (lambda (c) (every #'sh:has (needs (%prototype c))))
                (%ways class))))

(defmacro %taking (d takes form)
  (if takes
      `(let ,(loop :for name :in takes
                   :collect `(,name (getf (arguments ,d)
                                          ,(intern (symbol-name name) :keyword))))
         (declare (ignorable ,@takes))
         ,form)
      form))

(defmacro defdevice (name &key describes announces refreshes)
  (let ((class (%symbol name)) (d (gensym "D")))
    `(progn
       (defclass ,class (device) ()
         (:documentation ,(or describes "")))
       ,@(when announces `((defmethod announces ((,d ,class)) ,announces)))
       ,@(when refreshes `((defmethod refreshes ((,d ,class)) ,refreshes)))
       ',class)))

(defmacro %reads (word device key)
  (let ((fname (%reader-name device word)))
    `(eval-when (:compile-toplevel :load-toplevel :execute)
       (unless (fboundp ',fname)
         (setf (fdefinition ',fname)
               (lambda () (reading ,(%said device) ,key))))
       (export ',fname :sill/dev))))

(defmacro defdriver (name (&key needs announces refreshes takes rows) &body readings)
  (let* ((needs (if (listp needs) needs (list needs)))
         (kind (%symbol name))
         (class (if needs (%symbol (format nil "~a-~a" name (first needs))) kind))
         (d (gensym "D")) (n (gensym "KEY")) (v (gensym "VALUE")))
    `(progn
       ,@(when needs
           `((defclass ,class (,kind) ())
             (defmethod needs ((,d ,class)) ',needs)))
       ,@(when announces
           `((defmethod announces ((,d ,class)) (%taking ,d ,takes ,announces))))
       ,@(when refreshes `((defmethod refreshes ((,d ,class)) ,refreshes)))
       ,@(when rows `((defmethod rows ((,d ,class)) (%taking ,d ,takes ,rows))))
       ,@(when readings
           `((defmethod answered ((,d ,class))
               (append ',(loop :for row :in readings
                               :collect (intern (string-upcase
                                                 (symbol-name (first row)))
                                                :keyword))
                       (call-next-method)))))
       ,@(loop :for row :in readings
               :append (destructuring-bind (word &key reads writes) row
                         (let ((key (intern (string-upcase (symbol-name word))
                                            :keyword)))
                           `((defmethod read ((,d ,class) (,n (eql ,key)))
                               (declare (ignore ,n) (ignorable ,d))
                               (%taking ,d ,takes ,reads))
                             ,@(when writes
                                 `((defmethod write ((,d ,class) (,n (eql ,key)) ,v)
                                     (declare (ignore ,n) (ignorable ,d))
                                     (funcall (%taking ,d ,takes ,writes) ,v))))
                             (%reads ,word ,name ,key)))))
       ',class)))

(defmethod initialize-instance :after ((d device) &key)
  (setf (rows-of d) (rows d)))

(defun %row (d key)
  (find (%said key) (rows-of d) :key #'first :test #'equal))

(defun place (d key)
  (or (gethash key (places d))
      (setf (gethash key (places d))
            (let ((row (%row d key)))
              (g:derived (lambda ()
                           (g:depend-on (stirred d))
                           (if row
                               (funcall (second row))
                               (read d key)))
                         (lambda (value)
                           (let ((writes (and row (third row))))
                             (if writes
                                 (funcall writes value)
                                 (write d key value)))
                           (g:touch (stirred d))
                           value))))))

(defun device (what &rest arguments)
  (let ((name (%said what)))
    (or (gethash name *devices*)
        (let ((kind (device-class name)))
          (when kind
            (let ((d (make-instance (class-name (or (driver-for kind) kind))
                                    :name name :arguments arguments)))
              (setf (gethash name *devices*) d)
              (attend d)
              d))))))

(defun reading (what key &rest arguments)
  (let ((d (apply #'device what arguments)))
    (and d (place d key))))

(defun readings (what)
  (let ((d (device what)))
    (and d (sort (mapcar #'%said (answered d)) #'string<))))

(defun attend (d)
  (dolist (line (announces d))
    (let* ((heard (sh:streaming line))
           (w (g:watch heard (lambda (of said)
                               (declare (ignore of said))
                               (g:touch (stirred d)))
                       :when :always
                       :name (format nil "~a<-~a" (name d) line))))
      (push (list :watch w) *attending*)))
  (let ((every (refreshes d)))
    (when every
      (push (list :tick (g:repeat every (lambda () (g:touch (stirred d)))))
            *attending*)))
  d)

(defun leave ()
  (dolist (each *attending*)
    (destructuring-bind (kind it) each
      (ecase kind
        (:watch (g:unwatch it))
        (:tick (g:cancel it)))))
  (setf *attending* nil)
  (clrhash *devices*)
  (sh:forget-all))
