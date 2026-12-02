(defpackage #:harbor/wm
  (:use #:cl #:wayflan-client #:harbor/wayland/protocol #:harbor/layout)
  (:import-from #:harbor/wayland #:of)
  (:local-nicknames (#:g #:harbor/graph) (#:ui #:harbor/ui) (#:wl #:harbor/wayland)
                    (#:mode #:harbor/mode) (#:xkb #:xkb) (#:shm #:posix-shm))
  (:export
   #:windows #:outputs #:current-window #:layout
   #:output #:output-name #:output-x #:output-y #:output-width #:output-height
   #:output-area #:output-windows #:output-layout #:output-scale
   #:window #:window-id #:window-title #:window-app-id #:window-output
   #:window-width #:window-height #:window-hidden-p
   #:window-size-hints #:window-parent #:window-x #:window-y
   #:window-floating-p #:window-fullscreen-p #:window-maximized-p
   #:window-focus #:window-close #:window-next #:window-previous
   #:window-hide #:window-show #:end-session
   #:window-float #:window-unfloat #:window-fullscreen #:window-unfullscreen
   #:window-maximize #:window-unmaximize #:window-move #:window-resize
   #:window-minimize #:window-restore #:window-raise #:stacking
   #:window-minimized-p #:window-minimized-at
   #:defdecoration #:create-decoration #:forget-decoration #:decorations
   #:window-insets #:window-decoration #:*area-hook*
   #:window-capture #:window-identifier #:keep-windows
   #:window-space #:current-space #:switch-space #:space-next #:space-previous
   #:window-to-space #:spaces-in-use
   #:layout-now
   #:add-hook #:remove-hook #:run-hook
   #:*new-window-hook* #:*destroy-window-hook* #:*place-window-hook*
   #:*minimize-window-hook* #:*restore-window-hook* #:*interaction-hook*
   #:*first-click-policy*
   #:*focus-window-hook* #:*drop-window-hook* #:*new-output-hook* #:*destroy-output-hook*
   #:*mouse-focus-policy* #:*window-border-width* #:*window-border-color*
   #:*focused-border-color* #:*window-decoration* #:*window-capabilities*
   #:open-manager))
