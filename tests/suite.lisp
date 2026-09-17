(defpackage #:sill/test
  (:use #:cl #:fiveam #:sill)
  (:local-nicknames (#:g #:sill/graph) (#:ui #:sill/ui) (#:dev #:sill/dev)
                    (#:sh #:sill/sh) (#:wm #:sill/wm) (#:mode #:sill/mode))
  (:shadowing-import-from #:fiveam #:run)
  (:export #:run-them #:all))
(in-package #:sill/test)

(def-suite all)

(defun run-them ()
  (let ((results (run 'all)))
    (explain! results)
    (unless (results-status results)
      (uiop:quit 1))))
