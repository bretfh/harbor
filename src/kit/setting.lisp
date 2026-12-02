(in-package #:harbor/kit)

(defvar *settings* (make-hash-table :test 'eq :synchronized t))
(defvar *saved* nil)
(defvar *loaded* nil)

(defun settings-file ()
  (let ((state (or (uiop:getenv "XDG_STATE_HOME")
                   (format nil "~a/.local/state" (uiop:getenv "HOME")))))
    (merge-pathnames "harbor/settings.lisp" (format nil "~a/" state))))

(defun %load-settings ()
  (unless *loaded*
    (setf *loaded* t
          *saved* (ignore-errors
                   (with-open-file (in (settings-file) :if-does-not-exist nil)
                     (when in
                       (let ((*read-eval* nil) (*package* (find-package :keyword)))
                         (read in nil nil)))))))
  *saved*)

(defun %save-settings ()
  (let ((file (settings-file))
        (all (loop :for name :being :the :hash-keys :of *settings*
                     :using (hash-value cell)
                   :append (list (intern (symbol-name name) :keyword) (g:value cell)))))
    (ignore-errors
     (ensure-directories-exist file)
     (with-open-file (out file :direction :output :if-exists :supersede)
       (with-standard-io-syntax (prin1 all out))))))

(defun %setting (name default)
  (or (gethash name *settings*)
      (let* ((saved (getf (%load-settings) (intern (symbol-name name) :keyword) default))
             (cell (g:make-cell saved)))
        (setf (gethash name *settings*) cell)
        (g:name-place name cell)
        (g:watch cell (lambda (subject now)
                        (declare (ignore subject now))
                        (%save-settings))
                 :name name)
        cell)))

(defmacro defsetting (name default)
  `(progn (%setting ',name ,default)
          (defun ,name () (g:value ',name))
          (defun (setf ,name) (v) (setf (g:value ',name) v))
          ',name))

(defsetting larger-text nil)
(defsetting more-contrast nil)
(defsetting reduced-motion nil)
(defsetting accent "harbor")
