(in-package #:harbor/dev)

(defun %gsetting (schema key)
  (let ((it (sh:first-line (sh:argv "gsettings" "get" schema key))))
    (and it (string-trim "'" it))))

(defdevice gnome
  :describes "GNOME's desktop settings, as GNOME Settings writes them")

(defdriver gnome (:needs "gsettings"
                  :tails '("gsettings monitor org.gnome.desktop.interface"))
  (accent :reads (%gsetting "org.gnome.desktop.interface" "accent-color")))
