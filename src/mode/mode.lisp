(defpackage #:sill/mode
  (:use #:cl)
  (:shadow #:mode)
  (:local-nicknames (#:g #:sill/graph) (#:key #:sill/key))
  (:export
   #:mode #:define-mode #:modes #:mode-named #:current-mode #:with-mode
   #:keymap #:global-map #:global-set-key #:global-unset-key
   #:define-key #:undefine-key #:lookup-key #:keys-in-force #:chords-in-force
   #:press #:pending #:prefixp
   #:mode-value #:setq-mode #:setq-default #:values-in-force))
(in-package #:sill/mode)

;;; A mode is a class, and deriving one is deriving a class: what a mode holds
;;; is looked for in it and then in what it was derived from, which is the
;;; whole of the hierarchy. Keys and values are held the same way, so a mode
;;; that says nothing about a chord or a value gets what its parent says.

(defclass mode ()
  ((keys   :initform (make-hash-table :test 'equal) :reader keys-of)
   (values :initform (make-hash-table :test 'eq)    :reader values-of)))

(defvar *modes* (make-hash-table :test 'eq))
(defvar *current* (g:value nil))

(defmacro define-mode (name parents &body options)
  `(progn
     (defclass ,name ,(or parents '(mode)) () ,@options)
     (mode-named ',name)
     ',name))

(defun mode-named (name)
  (etypecase name
    (symbol (or (gethash name *modes*)
                (setf (gethash name *modes*) (make-instance name))))
    (string (let ((said (string-upcase name)))
              (loop :for key :being :the :hash-keys :of *modes*
                    :when (string= said (symbol-name key))
                      :do (return (gethash key *modes*)))))))

(defgeneric as-mode (it)
  (:method ((it mode)) it)
  (:method ((it symbol)) (mode-named it))
  (:method ((it string)) (mode-named it)))

(defun modes ()
  (sort (loop :for name :being :the :hash-keys :of *modes* :collect name)
        #'string< :key #'symbol-name))

(defun global-map () (mode-named 'mode))

(defun current-mode ()
  (or (g:held *current*) (global-map)))

(defun (setf current-mode) (it)
  (setf (g:held *current*) (and it (as-mode it)))
  it)

(defmacro with-mode (it &body body)
  `(let ((was (g:held *current*)))
     (unwind-protect (progn (setf (current-mode) ,it) ,@body)
       (setf (g:held *current*) was))))

;;; What a mode is derived from, nearest first, and only the modes: the
;;; standard classes above them hold nothing.

(defun %chain (m)
  (loop :for c :in (closer-mop:class-precedence-list (class-of m))
        :for had := (gethash (class-name c) *modes*)
        :when had :collect had))

;;; keys

(defun %spelled (chord) (key:spelled (key:chord (princ-to-string chord))))

(defun define-key (it chord does)
  (let ((m (as-mode it)) (chord (%spelled chord)))
    (setf (gethash chord (keys-of m)) does)
    (g:touch *current*)
    chord))

(defun undefine-key (it chord)
  (let ((m (as-mode it)) (chord (%spelled chord)))
    (remhash chord (keys-of m))
    (g:touch *current*)
    chord))

(defun global-set-key (chord does) (define-key (global-map) chord does))

(defun global-unset-key (chord) (undefine-key (global-map) chord))

(defun lookup-key (chord &optional (it (current-mode)))
  (let ((chord (%spelled chord)))
    (loop :for m :in (%chain (as-mode it))
          :for found := (gethash chord (keys-of m))
          :when found :do (return (values found m)))))

(defun keys-in-force (&optional (it (current-mode)))
  (let ((out nil))
    (dolist (m (reverse (%chain (as-mode it))) out)
      (maphash (lambda (chord does)
                 (setf out (cons (cons chord does)
                                 (remove chord out :key #'car :test #'string=))))
               (keys-of m)))))

(defvar *chords*
  (g:derived (lambda ()
               (g:depend-on *current*)
               (mapcar #'car (keys-in-force)))))

(defun chords-in-force () *chords*)

;;; what a chord does when it is pressed, prefixes and all

(defun pending () (key:pending))

(defun prefixp (chord &optional (it (current-mode)))
  (let ((n (length chord)))
    (find-if (lambda (each)
               (let ((had (car each)))
                 (and (> (length had) n)
                      (string= chord had :end2 n)
                      (char= #\Space (char had n)))))
             (keys-in-force it))))

(defun press (said &optional (it (current-mode)))
  (let* ((keys (append (key:pending) (key:chord (princ-to-string said))))
         (chord (key:spelled keys))
         (does (lookup-key chord it)))
    (cond (does
           (setf (key:pending) nil)
           (handler-case (progn (funcall does) :taken)
             (error (c) (g:note "~a: ~a" chord c) :taken)))
          ((prefixp chord it) (setf (key:pending) keys) :pending)
          (t (setf (key:pending) nil) :unbound))))

;;; values

(defun setq-mode (it name value)
  (setf (gethash name (values-of (as-mode it))) value))

(defun setq-default (name value)
  (setq-mode (global-map) name value))

(defun mode-value (name &optional (it (current-mode)))
  (loop :for m :in (%chain (as-mode it))
        :do (multiple-value-bind (found had) (gethash name (values-of m))
              (when had (return (values found m))))))

(defun (setf mode-value) (value name &optional (it (current-mode)))
  (setq-mode it name value))

(defun values-in-force (&optional (it (current-mode)))
  (let ((out nil))
    (dolist (m (reverse (%chain (as-mode it))) out)
      (maphash (lambda (name value)
                 (setf out (cons (cons name value) (remove name out :key #'car))))
               (values-of m)))))

(mode-named 'mode)
