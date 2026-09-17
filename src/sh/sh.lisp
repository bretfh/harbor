(defpackage #:sill/sh
  (:use #:cl)
  (:local-nicknames (#:g #:sill/graph))
  (:export
   #:sh #:did #:argv #:feed #:lines #:words #:number-in #:first-line
   #:has #:run #:launch #:streaming #:hearing #:quiet #:quiet-all
   #:*breath-seconds*))
(in-package #:sill/sh)

(defparameter *breath-seconds* 1/4)
(defparameter *lines-kept* 20)
(defparameter *asked-kept* 256)

(defparameter *out*
              '("GUIX_ENVIRONMENT" "CL_SOURCE_REGISTRY" "ASDF_OUTPUT_TRANSLATIONS"
                "LD_LIBRARY_PATH"))

(defvar *asked* (make-hash-table :test 'equal :synchronized t))

(defun %output (line)
  (multiple-value-bind (out err code)
                       (uiop:run-program (list "sh" "-c" line)
                                         :output '(:string :stripped t)
                                         :error-output nil :ignore-error-status t)
                       (declare (ignore err code))
                       out))

(defun %breathed () (* *breath-seconds* internal-time-units-per-second))

(defun %forget-stale (now)
  (let ((old (%breathed)))
    (maphash (lambda (line had)
               (when (> (- now (cdr had)) old) (remhash line *asked*)))
             *asked*)))

(defun asked (line)
  (let* ((now (get-internal-real-time))
         (had (gethash line *asked*)))
    (cond ((and had (< (- now (cdr had)) (%breathed)))
           (car had))
          (t (when (> (hash-table-count *asked*) *asked-kept*)
               (%forget-stale now))
             (let ((said (%output line)))
               (setf (gethash line *asked*) (cons said now))
               said)))))

(defun sh (control &rest arguments)
  (asked (apply #'format nil control arguments)))

(defun did (control &rest arguments)
  (%output (apply #'format nil control arguments)))

(defun argv (&rest words)
  (multiple-value-bind (out err code)
                       (uiop:run-program (mapcar #'princ-to-string (remove nil words))
                                         :output '(:string :stripped t)
                                         :error-output nil :ignore-error-status t)
                       (declare (ignore err code))
                       out))

(defun feed (line text)
  (with-input-from-string (in (princ-to-string text))
                          (uiop:run-program (list "sh" "-c" line) :input in :output nil
                                            :error-output nil
                                            :ignore-error-status t))
  t)

(defun lines (text)
  (remove "" (uiop:split-string (or text "") :separator '(#\N ewline))
          :test #'string=))

(defun words (text &optional (on #\S pace))
  (remove "" (uiop:split-string (or text "") :separator (list on))
          :test #'string=))

(defun number-in (text)
  (let* ((text (or text ""))
         (start (position-if (lambda (c) (or (digit-char-p c) (char= c #\-))) text)))
    (when start
      (let ((end (or (position-if-not (lambda (c) (or (digit-char-p c) (char= c #\.)))
                                      text :start (1+ start))
                     (length text))))
        (ignore-errors (read-from-string (subseq text start end)))))))

(defun first-line (text) (first (lines text)))

(defun has (command) (plusp (length (sh "command -v ~a 2>/dev/null" command))))

(defun %environment ()
  (remove-if (lambda (entry)
               (some (lambda (name)
                       (let ((prefix (concatenate 'string name "=")))
                         (and (>= (length entry) (length prefix))
                              (string= prefix entry :end2 (length prefix)))))
                     *out*))
             (sb-ext:posix-environ)))

(defun launch (argv)
  (uiop:launch-program argv :environment (%environment)
                       :directory (user-homedir-pathname)
                       :output nil :error-output nil))

(defun run (line)
  (launch (list "sh" "-l" "-c" (concatenate 'string "exec " line)))
  t)


(defparameter +tethered+
              "~a & sill_child=$!; trap 'kill $sill_child 2>/dev/null' EXIT; ~
   cat >/dev/null; kill $sill_child 2>/dev/null")

(defvar *streams* (make-hash-table :test 'equal :synchronized t))

(defclass heard (g:cell)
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
               (setf (g:value n) said)))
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

(defun quiet-all ()
  (maphash (lambda (line n) (declare (ignore line)) (quiet n)) *streams*)
  (clrhash *streams*)
  t)
