(defpackage #:harbor/dev
  (:use #:cl)
  (:shadow #:read #:write)
  (:local-nicknames (#:g #:harbor/graph) (#:sh #:harbor/sh))
  (:export
   #:device #:defdevice #:defdriver #:devices #:device-class #:driver-for
   #:needs #:arguments #:readings #:generation #:close-devices
   #:reader-names #:app-entries #:app-entry #:app-name #:app-icon #:app-launch #:icon-file #:name-app #:learn-app))
(in-package #:harbor/dev)

(defvar *devices* (make-hash-table :test 'equal))
(defvar %attending nil)
(defvar *reader-names* nil)

(defclass device ()
  ((name :initarg :name :reader name)
   (arguments :initarg :arguments :reader arguments :initform nil)
   (rows :initform nil :accessor rows-of)
   (generation :initform (g:make-cell 0) :reader generation)
   (generations :initform (make-hash-table :test 'equal) :reader generations)
   (places :initform (make-hash-table :test 'equal) :reader places)))

(defmethod print-object ((d device) stream)
  (print-unreadable-object (d stream :type t)
    (format stream "~a" (name d))))

(defgeneric needs (device) (:method ((d device)) nil))
(defgeneric tails (device) (:method ((d device)) nil))
(defgeneric how-often (device) (:method ((d device)) nil))
(defgeneric rows (device) (:method ((d device)) nil))
(defgeneric read (device key) (:method ((d device) key) (declare (ignore key)) nil))
(defgeneric fallback (device key)
  (:method ((d device) key) (declare (ignore key)) nil))
(defgeneric write (device key value)
  (:method ((d device) key value)
    (declare (ignore value))
    (error "~a answers ~(~a~), and takes no writing there." (name d) key)))
(defgeneric %keys (device)
  (:method ((d device)) (mapcar #'first (rows-of d))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun %name (name) (string-downcase (princ-to-string name)))
  (defun %symbol (name)
    (intern (string-upcase (princ-to-string name)) :harbor/dev))
  (defun %reader-name (device word)
    (intern (format nil "~a-~a" (string-upcase (princ-to-string device))
                    (string-upcase (princ-to-string word)))
            :harbor/dev)))

(defun publish (name)
  (pushnew name *reader-names*)
  (export name :harbor/dev)
  (let ((p (find-package '#:harbor)))
    (when p (import name p) (export name p)))
  name)

(defun reader-names () *reader-names*)

(defun device-class (name)
  (let* ((s (find-symbol (string-upcase (princ-to-string name)) :harbor/dev))
         (c (and s (find-class s nil))))
    (and c (subtypep c 'device) c)))

(defun devices ()
  (sort (mapcar (lambda (c) (%name (class-name c)))
                (sb-mop:class-direct-subclasses (find-class 'device)))
        #'string<))

(defun %prototype (class)
  (unless (sb-mop:class-finalized-p class) (sb-mop:finalize-inheritance class))
  (sb-mop:class-prototype class))

(defun %ways (kind) (reverse (sb-mop:class-direct-subclasses kind)))

(defun driver-for (class)
  (and class
       (find-if (lambda (c) (every #'sh:has (needs (%prototype c))))
                (%ways class))))

(defun clamped (v) (max 0 (min 100 v)))

(defun writes-line (line)
  (lambda (value) (declare (ignore value)) (sh:argv "sh" "-c" line) t))

(defun writes-argv (&rest words)
  (lambda (value) (apply #'sh:argv (append words (list value))) t))

(defun non-empty (text)
  (when (plusp (length text)) text))

(defmacro %taking (d takes form)
  (if takes
      `(let ,(loop :for name :in takes
                   :collect `(,name (getf (arguments ,d)
                                          ,(intern (symbol-name name) :keyword))))
         (declare (ignorable ,@takes))
         ,form)
      form))

(defmacro defdevice (name &key describes tails every)
  (let ((class (%symbol name)) (d (gensym "D")))
    `(progn
       (defclass ,class (device) ()
         (:documentation ,(or describes "")))
       ,@(when tails `((defmethod tails ((,d ,class)) ,tails)))
       ,@(when every `((defmethod how-often ((,d ,class)) ,every)))
       ',class)))

(defmacro %reads (word device key)
  (let ((fname (%reader-name device word))
        (v (gensym "V")))
    `(eval-when (:compile-toplevel :load-toplevel :execute)
       (unless (fboundp ',fname)
         (setf (fdefinition ',fname)
               (lambda () (g:value (reading ,(%name device) ,key))))
         (setf (fdefinition '(setf ,fname))
               (lambda (,v) (setf (g:value (reading ,(%name device) ,key)) ,v))))
       (g:name-place ',fname (lambda () (reading ,(%name device) ,key)))
       (publish ',fname))))

(defmacro defdriver (name (&key needs tails every takes rows) &body readings)
  (let* ((needs (if (listp needs) needs (list needs)))
         (kind (%symbol name))
         (class (if needs (%symbol (format nil "~a-~a" name (first needs))) kind))
         (d (gensym "D")) (n (gensym "KEY")) (v (gensym "VALUE")))
    `(progn
       ,@(when needs
           `((defclass ,class (,kind) ())
             (defmethod needs ((,d ,class)) ',needs)))
       ,@(when tails
           `((defmethod tails ((,d ,class)) (%taking ,d ,takes ,tails))))
       ,@(when every `((defmethod how-often ((,d ,class)) ,every)))
       ,@(when rows `((defmethod rows ((,d ,class)) (%taking ,d ,takes ,rows))))
       ,@(when readings
           `((defmethod %keys ((,d ,class))
               (append ',(loop :for row :in readings
                               :collect (intern (string-upcase
                                                 (symbol-name (first row)))
                                                :keyword))
                       (call-next-method)))))
       ,@(loop :for row :in readings
               :append (destructuring-bind (word &key reads writes else) row
                         (let ((key (intern (string-upcase (symbol-name word))
                                            :keyword)))
                           `((defmethod read ((,d ,class) (,n (eql ,key)))
                               (declare (ignore ,n) (ignorable ,d))
                               (%taking ,d ,takes ,reads))
                             ,@(when else
                                 `((defmethod fallback ((,d ,class) (,n (eql ,key)))
                                     (declare (ignore ,n) (ignorable ,d))
                                     ,else)))
                             ,@(when writes
                                 `((defmethod write ((,d ,class) (,n (eql ,key)) ,v)
                                     (declare (ignore ,n) (ignorable ,d))
                                     (funcall (%taking ,d ,takes ,writes) ,v))))
                             (%reads ,word ,name ,key)))))
       ',class)))

(defmethod initialize-instance :after ((d device) &key)
  (setf (rows-of d) (rows d)))

(defun %row (d key)
  (find (%name key) (rows-of d)
        :key (lambda (row) (%name (first row))) :test #'equal))

(defun %generation (d key)
  (or (gethash key (generations d))
      (setf (gethash key (generations d)) (g:make-cell 0))))

(defun %place (d key)
  (or (gethash key (places d))
      (setf (gethash key (places d))
            (let ((row (%row d key))
                  (mine (%generation d key)))
              (g:make-derived
               (lambda ()
                 (g:depend-on (generation d))
                 (g:depend-on mine)
                 (if row
                     (funcall (second row))
                     (let ((value (read d key)))
                       (if (null value) (fallback d key) value))))
               (lambda (value)
                 (let ((writes (and row (third row))))
                   (if writes
                       (funcall writes value)
                       (write d key value)))

                 (g:touch mine)
                 value))))))

(defun device (what &rest arguments)
  (let ((name (%name what)))
    (or (gethash name *devices*)
        (let ((kind (device-class name)))
          (when kind
            (let ((d (make-instance (class-name (or (driver-for kind) kind))
                                    :name name :arguments arguments)))
              (setf (gethash name *devices*) d)
              (%attend d)
              d))))))

(defun reading (what key &rest arguments)
  (let ((d (apply #'device what arguments)))
    (and d (%place d key))))

(defun readings (what)
  (let ((d (device what)))
    (and d (sort (mapcar #'%name (%keys d)) #'string<))))

(defun %attend (d)
  (dolist (line (tails d))
    (let* ((heard (sh:tail line))
           (w (g:watch heard (lambda (of now)
                               (declare (ignore of now))
                               (g:touch (generation d)))
                       :when :always
                       :name (format nil "~a<-~a" (name d) line))))
      (push (list :watch w) %attending)))
  (let ((seconds (how-often d)))
    (when seconds
      (push (list :tick (g:repeat seconds (lambda () (g:touch (generation d)))))
            %attending)))
  d)

(defun close-devices ()
  (dolist (each %attending)
    (destructuring-bind (kind it) each
      (ecase kind
        (:watch (g:unwatch it))
        (:tick (g:cancel it)))))
  (setf %attending nil)
  (clrhash *devices*)
  (sh:close-tails))
