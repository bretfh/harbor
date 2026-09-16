(require :asdf)
(handler-bind ((warning #'muffle-warning))
  (asdf:load-system :sill/all))

(let* ((into (or (uiop:getenv "SILL_SHOT") "/tmp/"))
       (config (uiop:getenv "SILL_CONFIG"))
       (file (if (and config (plusp (length config)))
                 config
                 (asdf:system-relative-pathname :sill "examples/init.lisp"))))
  (unless (sill:load-config file)
    (format t "~&nothing was declared by ~a~%" file)
    (uiop:quit 1))
  (let ((wrote (remove nil (sill/paint:every-surface :into into))))
    (if wrote
        (format t "~&~{wrote ~a~%~}" wrote)
        (progn (format t "~&no surface was shown~%") (uiop:quit 1)))))
