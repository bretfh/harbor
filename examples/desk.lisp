(in-package #:sill/user)

;;; What sill shows when there is no config of your own. It is a config: every
;;; form below is one a config can write, and sill loads this file the same way
;;; it would load yours.

(style ".bar" :background-color (glass :bg 0.9) :padding "10px" :min-width "56px")
(style ".pill" :background-color (color :bg-alt) :color (color :fg)
               :border-radius (radius) :padding "6px 0" :min-width "36px")
(style ".pill:hover" :background-color (color :bg-active))
(style ".clock" :color (color :fg) :font-size "17px")
(style ".panel" :background-color (glass :bg) :border-radius (radius)
                :padding "14px" :min-width "280px"
                :box-shadow "0 6px 18px #0a0a10")
(style ".panel-title" :color (color :fg-alt) :font-weight "bold")
(style ".level" :color (color :cyan-cooler) :background-color (color :bg-active))
(style ".ring-cpu" :color (color :red))
(style ".ring-ram" :color (color :blue))
(style ".ring-disk" :color (color :green))
(style ".window" :color (color :fg-dim) :padding "2px 8px")
(style ".window.on" :color (color :accent-fg) :background-color (color :accent)
                    :border-radius (radius) :font-weight "bold")

(defun percent (reading)
  (label (format nil "~d%" (value reading))))

(defsurface bar (:left 0 :top 0 :bottom 0 :reserve t :visible t)
  (centerbox :class "bar"
    :start (column :align :stretch :spacing 6
             (button :class "pill" :on-click '(toggle "sound")
                     (center (percent 'audio-volume)))
             (button :class "pill" :on-click '(toggle "sys")
                     (center (percent 'sys-cpu))))
    :center (column :align :center (label (sys-host)))
    :end (column :class "clock" :align :center
                 (label (clock-hour))
                 (label (clock-minute)))))

(defsurface sound (:top 8 :left 8)
  (column :class "panel" :align :stretch :spacing 10
    (label "Sound" :class "panel-title")
    (row :align :center :spacing 12
         (slider 'audio-volume :class "level" :low 0 :high 100 :expand 1)
         (percent 'audio-volume))
    (rule)
    (label (audio-sink))))

(defsurface sys (:top 8 :left 8)
  (column :class "panel" :align :stretch :spacing 12
    (label (format nil "~a@~a" (sys-user) (sys-host)) :class "panel-title")
    (row :align :center :spacing 18
         (ring 'sys-cpu  :class "ring-cpu"  :thickness 6 :diameter 56 (label "cpu"))
         (ring 'sys-ram  :class "ring-ram"  :thickness 6 :diameter 56 (label "ram"))
         (ring 'sys-disk :class "ring-disk" :thickness 6 :diameter 56 (label "dsk")))
    (rule)
    (row :spacing 8 (label "load")
         (label (format nil "~{~a~^ ~}" (sys-load))))))

(defun window-pill (each i)
  (declare (ignore i))
  (let ((id (getf each :id))
        (said (getf each :title)))
    (button :class (list "window" (when (eql id (current-window)) "on"))
            :on-click (lambda () (window-focus id))
            (label (if (plusp (length said)) said "(no title)")))))

(defsurface windows (:top 8 :right 8)
  (column :class "panel" :align :stretch :spacing 4
    (label "Windows" :class "panel-title")
    (rows (windows) #'window-pill)))

(setq-default 'terminal "foot")

(global-set-key "s-RET" '(run (mode-value 'terminal)))
(global-set-key "s-q"   '(window-close))
(global-set-key "s-j"   '(window-next))
(global-set-key "s-k"   '(window-previous))
(global-set-key "s-w"   '(toggle "windows"))

;;; Reading a line. The list is a place, so it filters as you type and
;;; reshuffles as the world moves under it.

(style ".read" :background-color (glass :bg) :border-radius (radius)
               :padding "14px" :margin "120px"
               :border-width "1px" :border-style "solid" :border-color (color :border))
(style ".read-prompt" :color (color :fg-alt) :font-weight "bold" :padding "0 8px 0 0")
(style ".read-query" :color (color :fg))
(style ".read-caret" :color (color :accent) :font-weight "bold")
(style ".read-line" :padding "0 0 8px 0")
(style ".read-row" :padding "4px 8px" :border-radius (radius) :color (color :fg-dim))
(style ".read-row.on" :background-color (color :accent) :color (color :accent-fg))
(style ".read-count" :color (color :fg-dim) :font-size "11px" :padding "6px 0 0 0")

(defun window-titles ()
  (mapcar (lambda (w) (getf w :title)) (windows)))

(global-set-key "s-x"
  '(read-from "Window: " 'windows
              :text (lambda (w) (getf w :title))
              :on-choose (lambda (w) (window-focus (getf w :id)))))
