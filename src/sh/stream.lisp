(in-package #:sill/sh)

(defparameter +tethered+
  "~a & sill_child=$!; trap 'kill $sill_child 2>/dev/null' EXIT; ~
   cat >/dev/null; kill $sill_child 2>/dev/null")

(defvar *streams* (make-hash-table :test 'equal :synchronized t))

(defclass heard (g:value)
  ((line :initarg :line :reader line)
   (took :initform nil :accessor took)
   (said :initform nil :accessor said)))

(defun hearing (n) (and (took n) t))

(defun hear (n)
  (unless (hearing n)
    (let ((it (uiop:launch-program
               (list "sh" "-c" (format nil +tethered+ (line n)))
               :input :stream :output :stream :error-output nil)))
      (setf (took n) it)
      (bordeaux-threads:make-thread
       (lambda ()
         (loop :with out := (uiop:process-info-output it)
               :for said := (handler-case (read-line out nil nil)
                              (stream-error () nil))
               :while said
               :do (sb-ext:atomic-update (slot-value n 'said)
                                         (lambda (old)
                                           (let ((next (cons said old)))
                                             (if (nthcdr *lines-kept* next)
                                                 (subseq next 0 *lines-kept*)
                                                 next))))
                   (setf (g:held n) said)))
       :name (format nil "sh ~a" (line n)))))
  n)

(defun quiet (n)
  (let ((it (took n)))
    (when it
      (ignore-errors (close (uiop:process-info-input it)))
      (ignore-errors (uiop:terminate-process it :urgent t))
      (ignore-errors (uiop:wait-process it))
      (setf (took n) nil)))
  n)

(defun streaming (line)
  (let ((n (or (gethash line *streams*)
               (setf (gethash line *streams*)
                     (make-instance 'heard :line line)))))
    (hear n)))

(defun forget-all ()
  (maphash (lambda (line n) (declare (ignore line)) (quiet n)) *streams*)
  (clrhash *streams*)
  t)
