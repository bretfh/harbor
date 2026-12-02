(require :asdf)
(handler-bind ((warning #'muffle-warning))
  (asdf:load-system :harbor/all))

(let* ((into (or (uiop:getenv "HARBOR_SHOT") "/tmp/"))
       (config (uiop:getenv "HARBOR_CONFIG"))
       (file (if (and config (plusp (length config)))
                 config
                 nil)))
  (unless (if file (harbor:load-config file) (harbor:load-desk))
    (format t "~&nothing was declared by ~a~%" file)
    (uiop:quit 1))
  (let ((wrote (remove nil (harbor/paint:every-surface :into into))))
    (if wrote
        (format t "~&~{wrote ~a~%~}" wrote)
        (progn (format t "~&no surface was shown~%") (uiop:quit 1)))))
