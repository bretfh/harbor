(in-package #:sill/dev)

(defun %environment-rows ()
  (loop :for entry :in (sb-ext:posix-environ)
        :for name := (subseq entry 0 (position #\= entry))
        :collect (list name
                       (let ((name name)) (lambda () (uiop:getenv name)))
                       (let ((name name))
                         (lambda (said)
                           (if (null said)
                               (sb-posix:unsetenv name)
                               (sb-posix:setenv name (princ-to-string said) 1))
                           said)))))

(defdevice env :describes "the environment this image was started in")

(defdriver env (:rows (%environment-rows)))

(defun env (name) (reading "env" (princ-to-string name)))
