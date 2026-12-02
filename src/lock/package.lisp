(defpackage #:harbor/lock
  (:use #:cl)
  (:local-nicknames (#:g #:harbor/graph) (#:ui #:harbor/ui) (#:wl #:harbor/wayland)
                    (#:mode #:harbor/mode) (#:read #:harbor/read))
  (:export #:lock #:locked-p #:lock-line #:lock-text #:lock-message #:lock-state #:try-unlock
           #:lock-after #:authenticate #:*lock-service* #:*lock-surface*))
