(defpackage #:sill/desk
  (:use #:cl #:sill/ui)
  (:local-nicknames (#:g #:sill/graph) (#:dev #:sill/dev) (#:sh #:sill/sh)
                    (#:wm #:sill/wm) (#:mode #:sill/mode))
  (:export #:bring-up #:take-down #:dressed))
(in-package #:sill/desk)

(defparameter +surfaces+ '("bar" "sound" "sys" "windows"))

(defun dressed ()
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
  (style ".window" (list :color (color :fg-dim) :padding "2px 8px"))
  (style ".window.on" (list :color (color :accent-fg)
                            :background-color (color :accent)
                            :border-radius (css-rad) :font-weight "bold")))

(defun percent (place)
  (label (format nil "~d%" (or (held place) 0))))

(defun asks-for (name)
  (toggling (shown (surface name))))

(defun %bar ()
  (centerbox :class "bar"
    :start (column :align :stretch :spacing 6
             (button :class "pill" :on-click (asks-for "sound")
                     (center (percent (dev:audio-volume))))
             (button :class "pill" :on-click (asks-for "sys")
                     (center (percent (dev:sys-cpu)))))
    :center (column :align :center (label (dev:sys-host)))
    :end (column :class "clock" :align :center
                 (label (dev:clock-hour))
                 (label (dev:clock-minute)))))
