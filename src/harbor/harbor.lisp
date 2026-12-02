(defpackage #:harbor
  (:use #:cl)
  (:import-from #:harbor/graph
   #:place #:cell #:derived #:make-cell #:make-derived
   #:value #:touch #:same #:name-place #:forget
   #:watch #:unwatch #:repeat #:cancel #:note #:later)
  (:import-from #:harbor/mode
   #:mode #:define-mode #:modes #:mode-named #:current-mode #:with-mode
   #:global-map #:global-set-key #:global-unset-key
   #:define-key #:undefine-key #:lookup-key #:keys-in-force #:chords-in-force #:chords-to-grab #:surface-mode #:settle
   #:press #:pending #:prefixp #:mode-value #:setq-mode #:setq-default)
  (:import-from #:harbor/sh
   #:sh #:argv #:feed #:lines #:words #:number-in #:first-line
   #:has #:run #:tail #:close-tail #:close-tails)
  (:import-from #:harbor/dev
   #:device #:defdevice #:defdriver #:devices #:readings #:generation
   #:app-entries #:app-entry #:app-name #:app-icon #:app-launch #:icon-file #:name-app #:learn-app
   #:app-entry #:app-name #:app-icon #:app-launch #:icon-file)
  (:import-from #:harbor/ui
   #:widget #:parts #:label #:rule #:gap #:picture #:calendar #:slider #:ring
   #:column #:row #:stack #:box #:center #:centerbox #:scroll #:action #:choice
   #:icon #:button #:image #:rows #:glyph #:positioned #:snapshot
   #:on-click #:on-change #:set-on-click #:set-on-change
   #:text #:css-class-name #:hint #:hoveredp #:chosen #:expand
   #:background-color #:background-image #:border-radius #:font-size
   #:padding #:margin #:min-width #:min-height
   #:top #:left #:bottom #:right #:width #:height #:fraction
   #:spacing #:align #:low #:high #:track #:thickness #:diameter
   #:year #:month #:day #:path #:fixed-width #:fixed-height #:offset
   #:confirm #:clicked-place
   #:medium #:text-size #:measure #:lay #:paint #:restyle #:style-of
   #:face #:ink #:with-faces #:faces
   #:theme #:themes #:themed #:define-theme #:set-face #:active #:color #:metric
   #:style #:styles #:defstyles #:put-sheet #:selector #:rules #:resolve #:classes
   #:glass #:mono #:radius #:hovered #:harbor-file
   #:surface #:surfaces #:defsurface #:defwindow #:create-surface #:*surface-up-hook*
   #:forget-surface #:name #:tree #:size #:visiblep #:windowp #:title
   #:show #:hide #:toggle #:reserve #:where)
  (:import-from #:harbor/paint #:draw #:every-surface)
  (:import-from #:harbor/layout
   #:layout #:layout-share #:layout-gaps #:arrange #:tall #:wide #:full #:stacked
   #:area #:area-x #:area-y #:area-width #:area-height
   #:placed #:placed-window #:placed-x #:placed-y #:placed-width #:placed-height
   #:placed-clip #:placed-stacking)
  (:import-from #:harbor/wm
   #:windows #:outputs #:current-window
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
   #:window-capture #:window-identifier
   #:window-space #:current-space #:switch-space #:space-next #:space-previous
   #:window-to-space #:spaces-in-use
   #:layout-now
   #:add-hook #:remove-hook #:run-hook
   #:*new-window-hook* #:*destroy-window-hook* #:*place-window-hook*
   #:*minimize-window-hook* #:*restore-window-hook* #:*interaction-hook*
   #:*first-click-policy*
   #:*focus-window-hook* #:*drop-window-hook* #:*new-output-hook* #:*destroy-output-hook*
   #:*mouse-focus-policy* #:*window-border-width* #:*window-border-color*
   #:*focused-border-color* #:*window-decoration* #:*window-capabilities*)
  (:import-from #:harbor/read
   #:read-from #:readingp #:read-prompt #:read-query #:read-point
   #:read-candidates #:read-chosen #:read-index #:read-on #:read-backward #:read-forward
   #:read-choose #:read-next #:read-previous #:read-accept #:read-cancel #:read-complete
   #:read-insert #:read-delete-backward #:read-delete-forward
   #:read-beginning #:read-end #:read-kill-line #:read-kill-word #:read-clear
   #:matches #:score)
  (:import-from #:harbor/menu
   #:popup #:popup-close #:popup-open-p #:popup-items #:popup-index
   #:popup-next #:popup-previous #:popup-choose #:popup-choose-at
   #:menu-rows #:enabledp)
  (:import-from #:harbor/live
   #:start-slynk #:stop-slynk #:slynk-running-p #:refresh
   #:on-wayland #:on-work #:current-screen)
  (:export

   #:place #:cell #:derived #:make-cell #:make-derived
   #:value #:touch #:same #:name-place #:forget
   #:watch #:unwatch #:repeat #:cancel #:note #:later #:step-value

   #:mode #:define-mode #:modes #:mode-named #:current-mode #:with-mode
   #:global-map #:global-set-key #:global-unset-key
   #:define-key #:undefine-key #:lookup-key #:keys-in-force #:chords-in-force #:chords-to-grab #:surface-mode #:settle
   #:press #:pending #:prefixp #:mode-value #:setq-mode #:setq-default

   #:sh #:argv #:feed #:lines #:words #:number-in #:first-line
   #:has #:run #:tail #:close-tail #:close-tails
   #:device #:defdevice #:defdriver #:devices #:readings #:generation
   #:app-entries #:app-entry #:app-name #:app-icon #:app-launch #:icon-file #:name-app #:learn-app

   #:widget #:parts #:label #:rule #:gap #:picture #:calendar #:slider #:ring
   #:column #:row #:stack #:box #:center #:centerbox #:scroll #:action #:choice
   #:icon #:button #:image #:rows #:glyph #:positioned #:snapshot
   #:on-click #:on-change #:set-on-click #:set-on-change
   #:text #:css-class-name #:hint #:hoveredp #:chosen #:expand
   #:background-color #:background-image #:border-radius #:font-size
   #:padding #:margin #:min-width #:min-height
   #:top #:left #:bottom #:right #:width #:height #:fraction
   #:spacing #:align #:low #:high #:track #:thickness #:diameter
   #:year #:month #:day #:path #:fixed-width #:fixed-height #:offset
   #:confirm #:clicked-place
   #:medium #:text-size #:measure #:lay #:paint #:restyle #:style-of
   #:face #:ink #:with-faces #:faces
   #:theme #:themes #:themed #:define-theme #:set-face #:active #:color #:metric
   #:style #:styles #:defstyles #:put-sheet #:selector #:rules #:resolve #:classes
   #:glass #:mono #:radius #:hovered #:harbor-file
   #:draw #:every-surface

   #:surface #:surfaces #:defsurface #:defwindow #:create-surface #:*surface-up-hook*
   #:forget-surface #:name #:tree #:size #:visiblep #:windowp #:title
   #:show #:hide #:toggle #:reserve #:where

   #:layout #:layout-share #:layout-gaps #:arrange #:tall #:wide #:full #:stacked
   #:area #:area-x #:area-y #:area-width #:area-height
   #:placed #:placed-window #:placed-x #:placed-y #:placed-width #:placed-height
   #:placed-clip #:placed-stacking
   #:windows #:outputs #:current-window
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
   #:window-capture #:window-identifier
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

   #:read-from #:readingp #:read-prompt #:read-query #:read-point
   #:read-candidates #:read-chosen #:read-index #:read-on #:read-backward #:read-forward
   #:read-choose #:read-next #:read-previous #:read-accept #:read-cancel #:read-complete
   #:read-insert #:read-delete-backward #:read-delete-forward
   #:read-beginning #:read-end #:read-kill-line #:read-kill-word #:read-clear
   #:matches #:score

   #:popup #:popup-close #:popup-open-p #:popup-items #:popup-index
   #:popup-next #:popup-previous #:popup-choose #:popup-choose-at
   #:menu-rows #:enabledp

   #:start-slynk #:stop-slynk #:slynk-running-p #:refresh
   #:on-wayland #:on-work #:current-screen
   #:config-file #:load-config #:load-desk #:desk-file #:boot #:shutdown #:leave #:exit-harbor #:main))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (dolist (n (harbor/dev:reader-names))
    (import n '#:harbor)
    (export n '#:harbor))
  (dolist (p '(#:harbor/kit #:harbor/lock))
    (do-external-symbols (n p)
      (import n '#:harbor)
      (export n '#:harbor))))

(in-package #:harbor)

(defun step-value (name by &key (low 0) (high 100))
  (let ((p (place name)))
    (unless p (error "~s is not a place to step." name))
    (setf (value p) (max low (min high (+ by (or (value p) 0)))))))

(defun config-file ()
  (let ((named (uiop:getenv "HARBOR_CONFIG"))
        (home (or (uiop:getenv "XDG_CONFIG_HOME")
                  (format nil "~a/.config" (uiop:getenv "HOME")))))
    (if (and named (plusp (length named)))
        (pathname named)
        (merge-pathnames "harbor/init.lisp" (format nil "~a/" home)))))

(defun load-config (&optional where)
  (let ((file (or where (config-file))))
    (when (and file (probe-file file))
      (let ((*package* (find-package :harbor/user)))
        (harbor/graph:noting (namestring file) (load file) file)))))

(defparameter +desk-files+ '("theme" "chrome" "bar" "dock" "motion" "desktop" "settings" "activity" "agents" "lock" "launcher" "keys"))

(defparameter +desk+
  '#.(let ((here (or *compile-file-truename* *load-truename*)))
       (mapcar (lambda (name)
                 (cons name (uiop:read-file-string
                             (merge-pathnames (format nil "../../desk/~a.lisp" name) here))))
               '("theme" "chrome" "bar" "dock" "motion" "desktop" "settings" "activity" "agents" "lock" "launcher" "keys"))))

(defun desk-file (name)
  (ignore-errors (harbor-file (format nil "desk/~a.lisp" name))))

(defun %desk-from-files ()
  (loop :for name :in +desk-files+
        :for file := (desk-file name)
        :always (and file (probe-file file) (load-config file))))

(defun %desk-from-image ()
  (let ((*package* (find-package :harbor/user)))
    (handler-case (progn (dolist (each +desk+ t)
                           (with-input-from-string (in (cdr each)) (load in))))
      (error (c) (note "the desktop harbor ships: ~a" c) nil))))

(defun load-desk ()
  (handler-bind ((sb-ext:compiler-note #'muffle-warning))
    (with-compilation-unit ()
      (and (or (%desk-from-files) (%desk-from-image))
           "the Harbor desk"))))

(defvar *screen* nil)

(defun boot (&key config)
  (setf harbor/mode:*run* (lambda (does) (harbor/graph:later does)))
  (setf harbor/graph:*broke*
        (lambda (condition what)
          (note "~@[~a: ~]~a" (and what (princ-to-string what))
                (remove #\Newline (princ-to-string condition)))))
  (let ((from (or (load-config config) (load-desk))))
    (if from
        (note "~a: ~d surface~:p declared" from (length (surfaces)))
        (note "no config, and no desktop to fall back on")))
  (when (harbor/wayland:availablep)
    (setf *screen* (harbor/wayland:open-screen :on-end #'%lost)))
  *screen*)

(defun shutdown ()
  (when *screen* (harbor/wayland:close-screen *screen*) (setf *screen* nil))
  (harbor/dev:close-devices)
  (harbor/graph:stop-work)
  t)

(defvar *leaving* (bordeaux-threads:make-semaphore))

(defvar *lost* nil)
(defvar *exiting* nil)

(defun %lost (screen)
  (declare (ignore screen))
  (note "the compositor is gone; leaving the seat")
  (setf *lost* (not *exiting*) *screen* nil)
  (leave))

(defun exit-harbor ()
  (note "exiting harbor; back to the login screen")
  (setf *exiting* t)
  (harbor/wm:end-session)
  (bordeaux-threads:make-thread (lambda () (sleep 1) (leave)) :name "exit")
  t)

(defparameter +stalled+ 10)

(defun %followed ()
  (let ((path (uiop:getenv "HARBOR_FOLLOWS")))
    (and path (plusp (length path)) (ignore-errors (truename path)))))

(defvar *started-as* nil)

(defun %home-changed-p ()
  (let ((now (%followed)))
    (and *started-as* now (not (equal now *started-as*)))))

(defun %watch ()
  (setf *started-as* (%followed))
  (bordeaux-threads:make-thread
   (lambda ()
     (loop
       (sleep 1)
       (when (and (%home-changed-p) (not (locked-p)))
         (note "the home profile has a new harbor; handing over to it")
         (ignore-errors (harbor/wm:keep-windows))
         (setf *lost* :replaced)
         (leave)
         (return))
       (let* ((s *screen*) (beat (and s (harbor/wayland:beat s))))
         (when (and beat (> (/ (- (get-internal-real-time) beat)
                            internal-time-units-per-second)
                         +stalled+))
           (note "the screen has not answered for ~d seconds; leaving the seat" +stalled+)
           (finish-output *error-output*)
           (sb-ext:exit :code 2 :abort t)))))
   :name "watchdog"))

(defun leave ()
  (bordeaux-threads:signal-semaphore *leaving*)
  t)

(defun main ()
  (sb-ext:disable-debugger)
  (unwind-protect
       (progn
         (dolist (signal (list sb-unix:sigterm sb-unix:sigint sb-unix:sighup))
           (sb-sys:enable-interrupt signal
                                    (lambda (&rest ignore)
                                      (declare (ignore ignore))
                                      (leave))))
         (boot)
         (%watch)
         (bordeaux-threads:wait-on-semaphore *leaving*))
    (ignore-errors (shutdown)))
  (finish-output *error-output*)
  (sb-ext:exit :code (case *lost* (:replaced 3) ((nil) 0) (t 1)) :abort t))

(defpackage #:harbor/user
  (:use #:cl #:harbor))
