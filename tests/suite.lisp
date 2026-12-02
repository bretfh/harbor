(defpackage #:harbor/test
  (:use #:cl #:fiveam #:harbor)
  (:local-nicknames (#:g #:harbor/graph) (#:ui #:harbor/ui) (#:dev #:harbor/dev)
                    (#:sh #:harbor/sh) (#:wm #:harbor/wm) (#:mode #:harbor/mode))
  (:shadowing-import-from #:fiveam #:run)
  (:export #:run-them #:all))
(in-package #:harbor/test)

(def-suite all)

(defun run-them ()
  (let ((results (run 'all)))
    (explain! results)
    (unless (results-status results)
      (uiop:quit 1))))
