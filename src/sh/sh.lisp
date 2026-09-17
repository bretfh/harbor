(defpackage #:sill/sh
  (:use #:cl)
  (:local-nicknames (#:g #:sill/graph))
  (:export
   #:sh #:argv #:feed #:run #:has
   #:lines #:words #:number-in #:first-line
   #:tail #:close-tail #:close-tails #:command
   #:*cache-seconds*))
(in-package #:sill/sh)

;;; Asking the shell a question.
;;;
;;; The answer stands for a moment. Several different readings shell out to the
;;; same line inside one pass -- audio-volume and audio-muted both run wpctl
;;; get-volume -- and the graph cannot see that, because they are different
;;; places asking the same question.

(defparameter *cache-seconds* 1/4)
(defparameter *cache-limit* 256)

(defvar *cache* (make-hash-table :test 'equal :synchronized t))

(defun %run (argv)
  (multiple-value-bind (out err code)
      (uiop:run-program argv :output '(:string :stripped t)
                             :error-output nil :ignore-error-status t)
    (declare (ignore err code))
    out))

(defun %stale-by () (* *cache-seconds* internal-time-units-per-second))

(defun %drop-stale (now)
  (let ((old (%stale-by)))
    (maphash (lambda (line had)
               (when (> (- now (cdr had)) old) (remhash line *cache*)))
             *cache*)))

(defun %cached (line)
  (let* ((now (get-internal-real-time))
         (had (gethash line *cache*)))
    (cond ((and had (< (- now (cdr had)) (%stale-by))) (car had))
          (t (%drop-stale now)
             (when (> (hash-table-count *cache*) *cache-limit*) (clrhash *cache*))
             (let ((out (%run (list "sh" "-c" line))))
               (setf (gethash line *cache*) (cons out now))
               out)))))

(defun sh (control &rest arguments)
  (%cached (apply #'format nil control arguments)))

(defun argv (&rest words)
  (%run (mapcar #'princ-to-string (remove nil words))))

(defun feed (line text)
  (with-input-from-string (in (princ-to-string text))
    (uiop:run-program (list "sh" "-c" line) :input in :output nil
                                            :error-output nil
                                            :ignore-error-status t))
  t)

(defun has (command) (plusp (length (sh "command -v ~a 2>/dev/null" command))))

;;; Text a program answered with

(defun lines (text)
  (remove "" (uiop:split-string (or text "") :separator '(#\Newline))
          :test #'string=))

(defun words (text &optional (on #\Space))
  (remove "" (uiop:split-string (or text "") :separator (list on))
          :test #'string=))

(defun first-line (text) (first (lines text)))

;; a reading that answers something other than a number has answered nothing:
;; "1.2.3" reads as a symbol, and a symbol reaching arithmetic breaks somewhere
;; else entirely.
(defun number-in (text)
  (let* ((text (or text ""))
         (start (position-if (lambda (c) (or (digit-char-p c) (char= c #\-))) text)))
    (when start
      (let* ((end (or (position-if-not (lambda (c) (or (digit-char-p c) (char= c #\.)))
                                       text :start (1+ start))
                      (length text)))
             (said (ignore-errors
                    (let ((*read-eval* nil))
                      (read-from-string (subseq text start end))))))
        (when (realp said) said)))))

;;; Starting something and not waiting for it.
;;;
;;; What sill was started with is sill's: a program it launches must not inherit
;;; the build environment, or every child gets sill's lisp source registry.

(defparameter +not-inherited+
  '("GUIX_ENVIRONMENT" "CL_SOURCE_REGISTRY" "ASDF_OUTPUT_TRANSLATIONS"
    "LD_LIBRARY_PATH"))

(defun %child-environment ()
  (remove-if (lambda (entry)
               (some (lambda (name)
                       (let ((prefix (concatenate 'string name "=")))
                         (and (>= (length entry) (length prefix))
                              (string= prefix entry :end2 (length prefix)))))
                     +not-inherited+))
             (sb-ext:posix-environ)))

(defun run (line)
  (uiop:launch-program (list "sh" "-l" "-c" (concatenate 'string "exec " line))
                       :environment (%child-environment)
                       :directory (user-homedir-pathname)
                       :output nil :error-output nil)
  t)

;;; Leaving a program running: tail -f, as a place holding its latest line.
;;;
;;; The child is tethered to our stdin, so it goes when we do even if sill is
;;; killed outright.

(defparameter +tether+
  "~a & sill_child=$!; trap 'kill $sill_child 2>/dev/null' EXIT; ~
   cat >/dev/null; kill $sill_child 2>/dev/null")

(defvar *tails* (make-hash-table :test 'equal :synchronized t))

(defclass tail (g:cell)
  ((command :initarg :command :reader command)
   (process :initform nil :accessor process)))

(defmethod print-object ((it tail) stream)
  (print-unreadable-object (it stream :type t)
    (format stream "~a~:[ closed~;~]" (command it) (process it))))

(defun %open-tail (n)
  (unless (process n)
    (let ((it (uiop:launch-program
               (list "sh" "-c" (format nil +tether+ (command n)))
               :input :stream :output :stream :error-output nil)))
      (setf (process n) it)
      (bordeaux-threads:make-thread
       (lambda ()
         (loop :with out := (uiop:process-info-output it)
               :for line := (handler-case (read-line out nil nil)
                              (stream-error () nil))
               :while line
               :do (setf (g:value n) line)))
       :name (format nil "tail ~a" (command n)))))
  n)

(defun tail (line)
  (%open-tail (or (gethash line *tails*)
                  (setf (gethash line *tails*)
                        (make-instance 'tail :command line)))))

(defun close-tail (n)
  (let ((it (process n)))
    (when it
      (ignore-errors (close (uiop:process-info-input it)))
      (ignore-errors (uiop:terminate-process it :urgent t))
      (ignore-errors (uiop:wait-process it))
      (setf (process n) nil)))
  n)

(defun close-tails ()
  (maphash (lambda (line n) (declare (ignore line)) (close-tail n)) *tails*)
  (clrhash *tails*)
  t)
