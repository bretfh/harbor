;;; The one package a config is written in. Everything below is said again
;;; here, so a config names no package and carries no prefix.

(defpackage #:sill
  (:use #:cl)
  (:import-from #:sill/graph
   #:place #:cell #:derived #:make-cell #:make-derived
   #:value #:touch #:same #:name-place #:forget
   #:watch #:unwatch #:repeat #:cancel #:note)
  (:import-from #:sill/mode
   #:mode #:define-mode #:modes #:mode-named #:current-mode #:with-mode
   #:global-map #:global-set-key #:global-unset-key
   #:define-key #:undefine-key #:lookup-key #:keys-in-force #:chords-in-force
   #:press #:pending #:prefixp #:mode-value #:setq-mode #:setq-default)
  (:import-from #:sill/sh
   #:sh #:argv #:feed #:lines #:words #:number-in #:first-line
   #:has #:run #:tail #:close-tail #:close-tails)
  (:import-from #:sill/dev
   #:device #:defdevice #:defdriver #:devices #:readings #:generation)
  (:import-from #:sill/ui
   #:widget #:parts #:label #:rule #:gap #:picture #:calendar #:slider #:ring
   #:column #:row #:stack #:box #:center #:centerbox #:scroll #:action #:choice
   #:icon #:button #:image #:rows #:glyph
   #:on-click #:on-change #:set-on-click #:set-on-change
   #:text #:css-class-name #:hint #:hoveredp #:chosen #:expand
   #:background-color #:background-image #:border-radius #:font-size
   #:padding #:margin #:min-width #:min-height
   #:top #:left #:bottom #:right #:width #:height #:fraction
   #:spacing #:align #:low #:high #:track #:thickness #:diameter
   #:year #:month #:day #:path #:fixed-width #:fixed-height #:offset
   #:confirm
   #:medium #:text-size #:measure #:lay #:paint #:restyle #:style-of
   #:face #:ink #:with-faces #:faces
   #:theme #:themes #:themed #:define-theme #:set-face #:active #:color #:metric
   #:style #:styles #:selector #:rules #:resolve #:classes
   #:glass #:mono #:radius #:hovered
   #:surface #:surfaces #:defsurface #:defwindow #:create-surface
   #:forget-surface #:name #:tree #:size #:visiblep #:windowp #:title
   #:show #:hide #:toggle #:reserve #:where)
  (:import-from #:sill/paint #:draw #:every-surface)
  (:import-from #:sill/wm
   #:layout #:tall #:wide #:full #:stacked #:arrange #:share #:gaps
   #:area #:placed #:x #:y #:id #:clip #:stacking
   #:windows #:outputs #:current-window
   #:window-focus #:window-close #:window-next #:window-previous
   #:window-hide #:window-show #:end-session)
  (:import-from #:sill/read
   #:read-from #:readingp #:read-prompt #:read-query #:read-point
   #:read-candidates #:read-chosen #:read-index #:read-backward #:read-forward
   #:read-next #:read-previous #:read-accept #:read-cancel #:read-complete
   #:read-insert #:read-delete-backward #:read-delete-forward
   #:read-beginning #:read-end #:read-kill-line #:read-kill-word #:read-clear
   #:matches #:score)
  (:import-from #:sill/live
   #:start-slynk #:stop-slynk #:slynk-running-p #:refresh
   #:on-wayland #:on-work #:current-screen)
  (:export
   ;; values
   #:place #:cell #:derived #:make-cell #:make-derived
   #:value #:touch #:same #:name-place #:forget
   #:watch #:unwatch #:repeat #:cancel #:note #:step-value
   ;; modes and chords
   #:mode #:define-mode #:modes #:mode-named #:current-mode #:with-mode
   #:global-map #:global-set-key #:global-unset-key
   #:define-key #:undefine-key #:lookup-key #:keys-in-force #:chords-in-force
   #:press #:pending #:prefixp #:mode-value #:setq-mode #:setq-default
   ;; the machine
   #:sh #:argv #:feed #:lines #:words #:number-in #:first-line
   #:has #:run #:tail #:close-tail #:close-tails
   #:device #:defdevice #:defdriver #:devices #:readings #:generation
   ;; widgets
   #:widget #:parts #:label #:rule #:gap #:picture #:calendar #:slider #:ring
   #:column #:row #:stack #:box #:center #:centerbox #:scroll #:action #:choice
   #:icon #:button #:image #:rows #:glyph
   #:on-click #:on-change #:set-on-click #:set-on-change
   #:text #:css-class-name #:hint #:hoveredp #:chosen #:expand
   #:background-color #:background-image #:border-radius #:font-size
   #:padding #:margin #:min-width #:min-height
   #:top #:left #:bottom #:right #:width #:height #:fraction
   #:spacing #:align #:low #:high #:track #:thickness #:diameter
   #:year #:month #:day #:path #:fixed-width #:fixed-height #:offset
   #:confirm
   #:medium #:text-size #:measure #:lay #:paint #:restyle #:style-of
   #:face #:ink #:with-faces #:faces
   #:theme #:themes #:themed #:define-theme #:set-face #:active #:color #:metric
   #:style #:styles #:selector #:rules #:resolve #:classes
   #:glass #:mono #:radius #:hovered
   #:draw #:every-surface
   ;; surfaces
   #:surface #:surfaces #:defsurface #:defwindow #:create-surface
   #:forget-surface #:name #:tree #:size #:visiblep #:windowp #:title
   #:show #:hide #:toggle #:reserve #:where
   ;; windows
   #:layout #:tall #:wide #:full #:stacked #:arrange #:share #:gaps
   #:area #:placed #:x #:y #:id #:clip #:stacking
   #:windows #:outputs #:current-window
   #:window-focus #:window-close #:window-next #:window-previous
   #:window-hide #:window-show #:end-session
   ;; reading a line
   #:read-from #:readingp #:read-prompt #:read-query #:read-point
   #:read-candidates #:read-chosen #:read-index #:read-backward #:read-forward
   #:read-next #:read-previous #:read-accept #:read-cancel #:read-complete
   #:read-insert #:read-delete-backward #:read-delete-forward
   #:read-beginning #:read-end #:read-kill-line #:read-kill-word #:read-clear
   #:matches #:score
   ;; talking to it while it runs, and starting it
   #:start-slynk #:stop-slynk #:slynk-running-p #:refresh
   #:on-wayland #:on-work #:current-screen
   #:config-file #:load-config #:boot #:shutdown #:leave #:main))

;; Every device reading is a function, and the symbol naming it is what a
;; widget binds to; both have to be reachable from here. The ones a config
;; declares itself arrive the same way, through sill/dev's PUBLISH.
(eval-when (:compile-toplevel :load-toplevel :execute)
  (dolist (n (sill/dev:reader-names))
    (import n '#:sill)
    (export n '#:sill)))

(in-package #:sill)

(defun step-value (name by &key (low 0) (high 100))
  (let ((p (place name)))
    (unless p (error "~s is not a place to step." name))
    (setf (value p) (max low (min high (+ by (or (value p) 0)))))))

(defun config-file ()
  (let ((home (or (uiop:getenv "XDG_CONFIG_HOME")
                  (format nil "~a/.config" (uiop:getenv "HOME")))))
    (merge-pathnames "sill/init.lisp" (format nil "~a/" home))))

;; A config that throws halfway has still declared whatever stood before the
;; form that threw; those surfaces stay up, and what went wrong is printed
;; where it happened rather than boiled down to one line.
(defun load-config (&optional where)
  (let ((file (or where (config-file))))
    (when (and file (probe-file file))
      (let ((*package* (find-package :sill/user)))
        (handler-case (progn (load file) file)
          (error (c)
            (note "~a: ~a" file c)
            (ignore-errors
             (let ((*print-pretty* nil))
               (sb-debug:print-backtrace :count 20 :stream *error-output*)))
            nil))))))

;; The desktop sill ships is a config file and nothing more, so every form it
;; needs is one a config can write. A machine that has the file reads the file;
;; one that does not -- an executable carried off on its own -- reads the copy
;; taken when it was built, which is the same bytes.
(defparameter +desk+
  #.(uiop:read-file-string
     (merge-pathnames "../../examples/desk.lisp"
                      (or *compile-file-truename* *load-truename*))))

(defun default-config ()
  (ignore-errors (asdf:system-relative-pathname :sill "examples/desk.lisp")))

(defun load-desk ()
  (let ((file (default-config)))
    (or (and file (load-config file))
        (let ((*package* (find-package :sill/user)))
          (handler-case (with-input-from-string (in +desk+)
                          (load in)
                          "the desktop sill ships")
            (error (c) (note "the desktop sill ships: ~a" c) nil))))))

(defvar *screen* nil)

(defun boot (&key config)
  (let ((from (or (load-config config) (load-desk))))
    (if from
        (note "~a: ~d surface~:p declared" from (length (surfaces)))
        (note "no config, and no desktop to fall back on")))
  (when (sill/wayland:availablep)
    (setf *screen* (sill/wayland:open-screen)))
  *screen*)

(defun shutdown ()
  (when *screen* (sill/wayland:close-screen *screen*) (setf *screen* nil))
  (sill/dev:close-devices)
  (sill/graph:stop-work)
  t)

(defvar *leaving* (bordeaux-threads:make-semaphore))

(defun leave ()
  (bordeaux-threads:signal-semaphore *leaving*)
  t)

;; A session ends by being told to, and what sill leaves behind if nobody
;; closes it is a tethered child per :tails line and four pool threads. The
;; tether script would get the children on its own; the point of shutting down
;; properly is that the compositor sees the surfaces go.
(defun main ()
  (unwind-protect
       (progn
         (dolist (signal (list sb-unix:sigterm sb-unix:sigint sb-unix:sighup))
           (sb-sys:enable-interrupt signal
                                    (lambda (&rest ignore)
                                      (declare (ignore ignore))
                                      (leave))))
         (boot)
         (bordeaux-threads:wait-on-semaphore *leaving*))
    (ignore-errors (shutdown)))
  0)

;;; Where a config is written. :use #:cl and #:sill, and nothing else.

(defpackage #:sill/user
  (:use #:cl #:sill))
