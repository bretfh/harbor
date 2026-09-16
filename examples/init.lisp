(in-package #:sill/user)

(style ".bar" (list :background-color (css-glass :bg 0.9)
                    :padding "10px" :min-width "56px"))
(style ".pill" (list :background-color (color :bg-alt) :color (color :fg)
                     :border-radius (css-rad) :padding "6px 0"
                     :min-width "36px"))
(style ".pill:hover" (list :background-color (color :bg-active)))
(style ".clock" (list :color (color :fg) :font-size "17px"))
(style ".panel" (list :background-color (css-glass :bg)
                      :border-radius (css-rad) :padding "14px"
                      :min-width "280px"
                      :box-shadow "0 6px 18px #0a0a10"))
(style ".panel-title" (list :color (color :fg-alt) :font-weight "bold"))
(style ".level" (list :color (color :cyan-cooler)
                      :background-color (color :bg-active)))
(style ".ring-cpu" (list :color (color :red)))
(style ".ring-ram" (list :color (color :blue)))
(style ".ring-disk" (list :color (color :green)))

(defun percent (place)
  (label (format nil "~d%" (or (held place) 0))))

(defsurface bar (:as 'bar)
  (centerbox :class "bar"
    :start (column :align :stretch :spacing 6
             (button :class "pill" :on-click (toggling (shown (surface "sound")))
                     (center (percent (dev:audio-volume))))
             (button :class "pill" :on-click (toggling (shown (surface "sys")))
                     (center (percent (dev:sys-cpu)))))
    :center (column :align :center (label (dev:sys-host)))
    :end (column :class "clock" :align :center
                 (label (dev:clock-hour))
                 (label (dev:clock-minute)))))

(defsurface sound (:as 'panel)
  (column :class "panel" :align :stretch :spacing 10
    (label "Sound" :class "panel-title")
    (row :align :center :spacing 12
         (slider (dev:audio-volume) :class "level" :low 0 :high 100 :expand 1)
         (percent (dev:audio-volume)))
    (rule)
    (label (or (held (dev:audio-sink)) "no sink"))))

(defsurface sys (:as 'panel)
  (column :class "panel" :align :stretch :spacing 12
    (label (format nil "~a@~a" (held (dev:sys-user)) (held (dev:sys-host)))
           :class "panel-title")
    (row :align :center :spacing 18
         (ring (dev:sys-cpu) :class "ring-cpu" :thickness 6 :diameter 56
               (label "cpu"))
         (ring (dev:sys-ram) :class "ring-ram" :thickness 6 :diameter 56
               (label "ram"))
         (ring (dev:sys-disk) :class "ring-disk" :thickness 6 :diameter 56
               (label "dsk")))
    (rule)
    (row :spacing 8 (label "load") (label (format nil "~{~a~^ ~}" (held (dev:sys-load)))))))

(style ".window" (list :color (color :fg-dim) :padding "2px 8px"))
(style ".window.on" (list :color (color :accent-fg)
                          :background-color (color :accent)
                          :border-radius (css-rad) :font-weight "bold"))

(defun a-window (each i)
  (declare (ignore i))
  (button :class (if (eql (getf each :id) (held (wm:focused))) "window on" "window")
          :on-click (let ((id (getf each :id)))
                      (lambda () (wm:focus (wm:the-manager) id)))
          (label (let ((said (getf each :title)))
                   (if (plusp (length said)) said "(no title)")))))

(defsurface windows (:as 'overlay)
  (column :class "panel" :align :stretch :spacing 4
    (label "Windows" :class "panel-title")
    (rows (wm:windows) #'a-window)))

(wm:bind "s-Return" (lambda () (sh:run-line "foot")))
(wm:bind "s-q" (lambda () (wm:close-focused (wm:the-manager))))
(wm:bind "s-j" (lambda () (wm:step-window (wm:the-manager) 1)))
(wm:bind "s-k" (lambda () (wm:step-window (wm:the-manager) -1)))
(wm:bind "s-w" (toggling (shown (surface "windows"))))
