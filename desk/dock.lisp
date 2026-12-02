(in-package #:harbor/user)

(defvar *dock*
  '((:app "nautilus" :id "org.gnome.Nautilus" :label "Files"
     :glyph "system-file-manager-symbolic" :tile "#3685e3")
    (:app "alacritty" :id "Alacritty" :label "Terminal"
     :glyph "utilities-terminal-symbolic" :tile "#3d3845")
    (:app "emacsclient -c -n" :id "emacs" :label "Emacs")
    (:app "google-chrome" :id "google-chrome" :label "Chrome")))

(defstyles dock ()
  (".dock" :background-image (gradient :dock-top :dock-bottom) :border-radius "12px"
           :padding "8px 12px 4px 12px" :margin "0 40px 0 40px"
           :box-shadow "0 0 2px 1px #14243a40, 0 6px 16px #10223a38")
  (".tile" :min-width "44px" :min-height "44px" :border-radius "10px")
  (".slot" :padding "0 12px" :border-radius "5px")
  (".slot:hover" :background-color "rgba(194, 186, 176, 0.65)")
  (".glyph" :min-width "26px" :min-height "26px" :color "#ffffff")
  (".app-art" :min-width "44px" :min-height "44px")
  (".thumb" :object-fit "contain" :min-width "72px" :min-height "44px")
  (".slot-label" :font-size (px 10) :color (color :ink))
  (".running" :min-width "6px" :min-height "3px" :border-radius "2px"
              :background-color (color :running))
  (".resting" :min-width "6px" :min-height "3px")
  (".shelf" :min-width "1px" :min-height "44px" :background-color "#b5afa7"))

(defun tile-class (item)
  (format nil "tile-~(~a~)" (remove #\Space (getf item :label))))

(defun dress-tiles ()
  (dolist (item *dock*)
    (let ((tile (getf item :tile)))
      (when tile (style (format nil ".~a" (tile-class item)) :background-color tile)))))

(dress-tiles)
(defun pinned-id (item) (getf item :id))

(defun app-running-p (id) (and (app-windows id) t))

(defun pick-up (id command)
  (let* ((all (app-windows id))
         (shown (remove-if #'window-minimized-p all)))
    (cond (shown (window-focus (first shown)))
          (all (restore (first all)))
          (t (run (format nil "setsid -f ~a" command))))))

(defun tile-art (item)
  (let* ((glyph (getf item :glyph))
         (id (pinned-id item)))
    (if glyph
        (center :class (list "tile" (tile-class item))
                (image (or (icon-file glyph :kinds '("symbolic/legacy" "symbolic/apps" "symbolic/places"))
                           "")
                       :class "glyph"))
        (image (or (app-icon id) "") :class "app-art"))))

(defun dock-slot (art text running does)
  (button :class "slot" :on-click does
          (column :align :center :spacing 2
                  art
                  (gap :class (if running "running" "resting") :expand 0)
                  (label text :class "slot-label"))))

(defun pinned-slot (item)
  (let ((id (pinned-id item)) (command (getf item :app)))
    (dock-slot (tile-art item) (getf item :label) (app-running-p id)
               (lambda () (pick-up id command)))))

(defun loose-ids ()
  (let ((pinned (mapcar #'pinned-id *dock*)))
    (remove-duplicates
     (loop :for w :in (windows)
           :for id := (window-app w)
           :unless (or (zerop (length id)) (member id pinned :test #'equal))
             :collect id)
     :test #'equal)))

(defun loose-slot (id)
  (dock-slot (image (or (app-icon id) "") :class "app-art") (app-name id) t
             (lambda () (pick-up id id))))

(defun app-label (id)
  (or (getf (find id *dock* :key #'pinned-id :test #'equal) :label) (app-name id)))

(defun minimized-slot (w)
  (dock-slot (let ((shot (shot-of w)))
               (if shot
                   (snapshot shot :class "thumb")
                   (image (or (app-icon (window-app w)) "") :class "app-art")))
             (let ((name (or (app-label (window-app w)) (window-title w) "")))
               (if (> (length name) 12) (format nil "~a…" (subseq name 0 11)) name))
             nil (lambda () (restore w))))

(defsurface dock (:bottom 15 :layer :top :visible t)
  (let ((minimized (sort (remove-if-not (lambda (w) (and (window-minimized-p w) (plusp (length (window-app w)))))
                                        (copy-list (windows)))
                         #'< :key #'window-minimized-at)))
    (apply #'row :class "dock" :align :end :spacing 0
           (append (mapcar #'pinned-slot *dock*)
                   (mapcar #'loose-slot (loose-ids))
                   (when minimized (list (center (gap :class "shelf" :expand 0))))
                   (mapcar #'minimized-slot minimized)))))
