(in-package #:sill/wm)

(defvar *keys* nil)
(defvar *pending* nil)
(defvar *chords-moved* nil)

(defun %moved ()
  (when *chords-moved* (funcall *chords-moved*))
  nil)

(defun bound () (reverse *keys*))

(defun chords () (mapcar #'car (bound)))

(defun bind (chord does)
  (let ((chord (ui:spelled (ui:chord (princ-to-string chord)))))
    (setf *keys* (cons (cons chord does)
                       (remove chord *keys* :key #'car :test #'string=)))
    (%moved)
    chord))

(defun unbind (chord)
  (let ((chord (ui:spelled (ui:chord (princ-to-string chord)))))
    (setf *keys* (remove chord *keys* :key #'car :test #'string=))
    (%moved)
    chord))

(defun pending () *pending*)

(defun %binding (chord) (cdr (assoc chord *keys* :test #'string=)))

(defun %prefixp (chord)
  (let ((n (length chord)))
    (find-if (lambda (each)
               (and (> (length (car each)) n)
                    (string= chord (car each) :end2 n)
                    (char= #\Space (char (car each) n))))
             *keys*)))

(defun press (said)
  (let* ((keys (append *pending* (ui:chord (princ-to-string said))))
         (chord (ui:spelled keys))
         (does (%binding chord)))
    (cond (does
           (setf *pending* nil)
           (handler-case (progn (funcall does) :taken)
             (error (c) (g:note "~a: ~a" chord c) :taken)))
          ((%prefixp chord) (setf *pending* keys) :pending)
          (t (setf *pending* nil) :unbound))))
