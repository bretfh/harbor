(in-package #:harbor/user)

(setf *mouse-focus-policy* :click)

(setf *window-border-width* 4
      *window-border-color* (color :bg-alt)
      *focused-border-color* (color :accent)
      *window-decoration* :server)

(defparameter +cascade+ 36)
(defparameter +opens-at+ '(120 . 90))

(defvar *opened* 0)

(add-hook *new-window-hook*
          (lambda (w)
            (setf (window-floating-p w) t)
            (incf *opened*)))

(add-hook *destroy-window-hook*
          (lambda (w) (declare (ignore w)) (setf *opened* (max 0 (1- *opened*)))))

(add-hook *place-window-hook*
          (lambda (w)
            (when (and (window-floating-p w) (zerop (window-x w)))
              (let ((step (* +cascade+ (mod *opened* 6))))
                (placed w :x (+ (car +opens-at+) step)
                          :y (+ (cdr +opens-at+) step)
                          :width (max 480 (window-width w))
                          :height (max 320 (window-height w))
                          :stack :top)))))

(defun window-nudge (w dx dy)
  (when w
    (incf (window-x w) dx)
    (incf (window-y w) dy)
    (layout-now)))

(defun window-grow (w dw dh)
  (when w
    (setf (window-width w) (max 120 (+ (window-width w) dw))
          (window-height w) (max 80 (+ (window-height w) dh)))
    (layout-now)))

(defun window-fullscreen-toggle (w)
  (when w
    (if (window-fullscreen-p w) (window-unfullscreen w) (window-fullscreen w))))

(defun window-maximize-toggle (w)
  (when w
    (if (window-maximized-p w) (window-unmaximize w) (window-maximize w))))

(global-set-key "s-Left"    '(window-nudge (current-window) -40 0))
(global-set-key "s-Right"   '(window-nudge (current-window) 40 0))
(global-set-key "s-Up"      '(window-nudge (current-window) 0 -40))
(global-set-key "s-Down"    '(window-nudge (current-window) 0 40))
(global-set-key "s-S-Left"  '(window-grow (current-window) -60 0))
(global-set-key "s-S-Right" '(window-grow (current-window) 60 0))
(global-set-key "s-S-Up"    '(window-grow (current-window) 0 -60))
(global-set-key "s-S-Down"  '(window-grow (current-window) 0 60))
(global-set-key "s-j"       '(window-next))
(global-set-key "s-k"       '(window-previous))
(global-set-key "s-q"       '(window-close (current-window)))
(global-set-key "s-f"       '(window-fullscreen-toggle (current-window)))
(global-set-key "s-S-f"     '(window-maximize-toggle (current-window)))
(global-set-key "s-Mouse1"  '(window-move))
(global-set-key "s-Mouse3"  '(window-resize))
(global-set-key "s-RET"     '(run "foot"))
(global-set-key "s-x"
  '(read-from "Window: " 'windows :text #'window-title :on-choose #'window-focus))

(style ".read" :background-color (glass :bg) :border-radius (radius)
               :padding "14px" :margin "160px 320px"
               :border-width "1px" :border-style "solid"
               :border-color (color :border))
(style ".read-prompt" :color (color :fg-alt) :font-weight "bold" :padding "0 8px 0 0")
(style ".read-query" :color (color :fg))
(style ".read-caret" :background-color (color :accent) :min-width "2px" :min-height "15px")
(style ".read-row" :padding "3px 8px" :border-radius (radius) :color (color :fg-dim))
(style ".read-row.on" :background-color (color :accent) :color (color :accent-fg))
(style ".read-count" :color (color :fg-dim) :font-size "11px" :padding "6px 0 0 0")

(style ".strip" :background-color (glass :bg 0.92) :padding "6px 12px")
(style ".strip-name" :color (color :fg-dim) :padding "0 10px 0 0")
(style ".strip-name.on" :color (color :accent-fg) :background-color (color :accent)
                        :border-radius (radius) :padding "0 10px")
(style ".strip-count" :color (color :fg-dim) :padding "0 0 0 10px")

(defun strip-name (w i)
  (declare (ignore i))
  (label (let ((title (window-title w)))
           (if (plusp (length title)) title "(no title)"))
         :class (list "strip-name" (when (eq w (current-window)) "on"))))

(defsurface strip (:left 0 :right 0 :top 0 :reserve t :visible t)
  (apply #'row :class "strip" :align :center :spacing 6
         (label "float" :class "strip-count")
         (append
          (loop :for w :in (windows) :collect (strip-name w 0))
          (list
           (gap)
           (label (format nil "~d window~:p" (length (windows))) :class "strip-count")
           (label (format nil "~a:~a" (clock-hour) (clock-minute))
                  :class "strip-count")))))
