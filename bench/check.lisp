(require :asdf)

(defparameter +mine+
  '(:harbor/graph :harbor/mode :harbor/sh :harbor/dev :harbor/ui :harbor/paint :harbor/layout
    :harbor/wayland :harbor/wm :harbor/read :harbor/menu :harbor/live :harbor :harbor/all))

(defvar *warnings* nil)

(defun minep (condition)
  (let ((*package* (find-package :cl-user))
        (*print-pretty* nil))
    (and (not (typep condition 'sb-int:package-at-variance))
         (not (typep condition 'sb-kernel:redefinition-warning))
         (search "HARBOR" (princ-to-string condition))
         t)))

(handler-bind ((warning (lambda (c)
                          (when (minep c)
                            (push (list (type-of c) (princ-to-string c)) *warnings*)))))
  (asdf:load-system :harbor/all :force +mine+))

(let ((warnings (reverse *warnings*)))
  (cond ((null warnings)
         (princ :loaded)
         (terpri)
         (sb-ext:exit :code 0))
        (t
         (format t "~&~d warning~:p from harbor's own code:~%" (length warnings))
         (loop :for (kind text) :in warnings
               :do (format t "  ~(~a~): ~a~%" kind text))
         (finish-output)
         (sb-ext:exit :code 1))))
