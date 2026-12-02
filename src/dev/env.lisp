(in-package #:harbor/dev)

(defun %environment-rows ()
  (loop :for entry :in (sb-ext:posix-environ)
        :for name := (subseq entry 0 (position #\= entry))
        :collect (list name
                       (let ((name name)) (lambda () (uiop:getenv name)))
                       (let ((name name))
                         (lambda (value)
                           (if (null value)
                               (sb-posix:unsetenv name)
                               (sb-posix:setenv name (princ-to-string value) 1))
                           value)))))

(defdevice env :describes "the environment this image was started in")

(defdriver env (:rows (%environment-rows)))
