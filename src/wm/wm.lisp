(in-package #:harbor/wm)

(defun open-manager (d &key screen on-render on-chord)
  (let* ((it (of d))
         (registry (wl-display.get-registry it))
         (found nil)
         (layers nil)
         (chords nil)
         (toplevels nil)
         (sources nil)
         (copies nil))
    (push (evlambda
            (:global (name interface version)
             (case (alexandria:when-let ((c (find-interface-named interface)))
                     (class-name c))
               (river-window-manager-v1
                (setf found (wl-registry.bind registry name
                                              'river-window-manager-v1
                                              (min version 6))))
               (river-layer-shell-v1
                (setf layers (wl-registry.bind registry name
                                               'river-layer-shell-v1
                                               (min version 1))))
               (river-xkb-bindings-v1
                (setf chords (wl-registry.bind registry name
                                               'river-xkb-bindings-v1
                                               (min version 3))))
               (ext-foreign-toplevel-list-v1
                (setf toplevels (wl-registry.bind registry name
                                                  'ext-foreign-toplevel-list-v1 1)))
               (ext-foreign-toplevel-image-capture-source-manager-v1
                (setf sources (wl-registry.bind registry name
                                                'ext-foreign-toplevel-image-capture-source-manager-v1 1)))
               (ext-image-copy-capture-manager-v1
                (setf copies (wl-registry.bind registry name
                                               'ext-image-copy-capture-manager-v1 1))))))
          (wl-proxy-hooks registry))
    (wl-display-roundtrip it)
    (when found
      (let ((w (make-instance 'wm :manager found :layers layers :screen screen
                                  :chords (make-chords chords :handler on-chord)
                                  :on-render on-render)))
        (setf (capturer-of w) (make-capturer toplevels sources copies))
        (push (evlambda
                (:window (window) (%window-events w (%window w window)))
                (:output (output) (%output-events w output))
                (:seat (seat) (%seat-events w seat))
                (:manage-start () (%manage w))
                (:render-start ()
                 (when (on-render w) (funcall (on-render w)))
                 (river-window-manager-v1.render-finish found))
                (:session-locked () nil)
                (:session-unlocked () nil)
                (:unavailable ()
                 (g:note "another window manager has this compositor")
                 (ignore-errors
                   (river-window-manager-v1.destroy found)))
                (:finished ()
                 (ignore-errors
                   (river-window-manager-v1.destroy found))))
              (wl-proxy-hooks found))
        (wl-display-roundtrip it)
        (g:note "harbor is the window manager")
        w))))

(defvar *watching* nil)
(defvar *laid* nil)

(defmethod wl:on-manage ((s wl:screen) d)
  (%load-kept)
  (let ((w (open-manager d :screen s
                           :on-render (lambda () (wl:on-render s))
                           :on-chord (lambda (spec) (wl:on-chord s spec)))))
    (when w
      (setf *wm* w (wl:wm s) w)
      (setf (wl:chrome (wl:shell s)) (manager w))

      (when *watching* (g:unwatch *watching*))
      (setf *watching*
            (g:watch (g:place 'mode:chords-to-grab)
                     (lambda (of chords)
                       (declare (ignore of))
                       (bind-chords w chords))
                     :name "wm<-chords"))
      (bind-chords w (mode:chords-to-grab))

      (when *laid* (g:unwatch *laid*))
      (setf *laid*
            (g:watch (g:place 'layout)
                     (lambda (of now)
                       (declare (ignore of now))
                       (wl:on-wayland s (lambda () (cycle w))))
                     :name "wm<-layout")))
    w))

(defmethod wl:on-place ((s wl:screen))
  (let ((w *wm*)) (when w (cycle w))))

(defun %fullscreen-node (w)
  (let ((top (or (let ((it (focused-of w)))
                   (and it (window-fullscreen-p it) (%shown-p it) it))
                 (find-if #'%shown-p (stacking-of w)))))
    (and top (window-fullscreen-p top) (window-node top))))

(defmethod wl:on-render ((s wl:screen))
  (let ((w *wm*))
    (when w
      (handler-case (progn (%place-now w) (%borders-now w) (%decorations-render w))
        (error (c) (g:note "the render sequence: ~a" c))))
    (let ((wl::*under* (and w (%fullscreen-node w))))
      (dolist (p (wl:panes s))
        (when (wl:chromep p)
          (handler-case (wl:render p)
            (error (c) (g:note "on-render ~a: ~a" (wl:name p) c))))))))

(defmethod wl:on-grab ((s wl:screen) wantedp)
  (let ((w *wm*))
    (when w
      (setf (grabbed w) (and wantedp t))
      (cycle w)))
  t)

(defmethod wl:on-chord ((s wl:screen) spec)
  (wl:on-work s
              (lambda ()
                (when spec
                  (let ((answer (mode:press spec)))
                    (when (eq answer :pending)
                      (wl:on-wayland s (lambda () (eat-next (wl:wm s)))))))))
  t)

(setf mode:*focused-name*
      (lambda ()
        (let* ((name (ui:keyboard-surface))
               (it (and name (ui:surface name))))
          (and it (ui:visiblep it) name))))

(g:watch (g:place 'ui::keyboard-surface)
         (lambda (subject name)
           (declare (ignore subject name))
           (mode:settle))
         :name 'mode<-keyboard)
