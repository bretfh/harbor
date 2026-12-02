(in-package #:harbor/ui)

(defvar *root* nil)

(defun harbor-file (path)
  (if *root*
      (merge-pathnames path *root*)
      (asdf:system-relative-pathname :harbor/ui path)))
