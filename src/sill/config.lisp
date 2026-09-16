(defpackage #:sill
  (:use #:cl)
  (:local-nicknames (#:g #:sill/graph) (#:ui #:sill/ui) (#:paint #:sill/paint))
  (:export #:config-file #:load-config #:main))
(in-package #:sill)

(defun config-file ()
  (let ((home (or (uiop:getenv "XDG_CONFIG_HOME")
                  (format nil "~a/.config" (uiop:getenv "HOME")))))
    (merge-pathnames "sill/init.lisp" (format nil "~a/" home))))

(defun load-config (&optional where)
  (let ((file (or where (config-file))))
    (when (probe-file file)
      (let ((*package* (find-package :sill/user)))
        (handler-case (progn (load file) file)
          (error (c)
            (g:note "~a: ~a" file c)
            nil))))))
