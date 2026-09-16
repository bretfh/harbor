(in-package #:sill/user)

(defvar *volume* (g:value 62))
(defvar *battery* (g:value 87))
(defvar *hour* (g:value "09"))
(defvar *minute* (g:value "41"))
(defvar *workspaces* (g:value '("1" "2" "3" "4")))
(defvar *here* (g:value "2"))

(style ".bar" (list :background-color (css-glass :bg 0.9)
                    :padding "10px" :min-width "56px"))
(style ".pill" (list :background-color (color :bg-alt) :color (color :fg)
                     :border-radius (css-rad) :padding "6px 0"
                     :min-width "36px"))
(style ".pill.on" (list :background-color (color :accent)
                        :color (color :accent-fg) :font-weight "bold"))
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

(defun a-workspace (each i)
  (declare (ignore i))
  (button :class (if (string= each (held *here*)) "pill on" "pill")
          :on-click (list (list *here* each))
          (center (label each))))

(defsurface bar (:as 'bar)
  (centerbox :class "bar"
    :start (column :align :stretch :spacing 6 (rows *workspaces* #'a-workspace))
    :center (column :align :center (label "sill"))
    :end (column :align :center :spacing 10
                 (button :class "pill" :on-click (toggling (shown (surface "sound")))
                         (center (label (format nil "~d%" (held *volume*)))))
                 (column :class "clock" :align :center
                         (label *hour*) (label *minute*)))))

(defsurface sound (:as 'panel)
  (column :class "panel" :align :stretch :spacing 10
    (label "Sound" :class "panel-title")
    (row :align :center :spacing 12
         (slider *volume* :class "level" :low 0 :high 100 :expand 1)
         (label (format nil "~d%" (held *volume*))))
    (rule)
    (row :align :center :spacing 18
         (ring (g:value 34) :class "ring-cpu" :thickness 6 :diameter 56
               (label "cpu"))
         (ring (g:value 71) :class "ring-ram" :thickness 6 :diameter 56
               (label "ram"))
         (column :align :center
                 (label (format nil "~d%" (held *battery*)))
                 (label "battery")))))
