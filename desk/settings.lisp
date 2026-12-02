(in-package #:harbor/user)

(defun wallpaper-label (name)
  (string-capitalize (substitute #\Space #\- name)))

(defapp settings (:title "Harbor Settings" :width 520 :height 640 :icon "preferences-system")
  (column :align :stretch :expand 1
          (column :class "kit-content" :spacing 22 :align :stretch :expand 1
                  (heading "Harbor Settings")
                  (section "Appearance"
                           (labelled "Accent color" (dropdown 'accent (accents))))
                  (section "Seeing"
                           (checkbox "Larger text" 'larger-text)
                           (checkbox "Increase contrast" 'more-contrast)
                           (checkbox "Reduce motion" 'reduced-motion)
                           (caption "These apply to Harbor's own windows, menus and Dock."))
                  (section "Clock"
                           (segmented 'clock-24 '(("12-hour" nil) ("24-hour" t))))
                  (section "Lock"
                           (labelled "Lock when idle for"
                                     (dropdown 'lock-after-minutes
                                               '(("5 minutes" 5) ("10 minutes" 10) ("30 minutes" 30)
                                                 ("1 hour" 60) ("Never" 0)))))
                  (section "Desktop"
                           (labelled "Wallpaper"
                                     (dropdown 'wallpaper
                                               (mapcar (lambda (name) (list (wallpaper-label name) name))
                                                       (wallpapers))))))
          (footer (command "More Settings…"
                           (lambda () (run "setsid -f env XDG_CURRENT_DESKTOP=GNOME gnome-control-center")))
                  (gap :expand 1)
                  (command "Done" (lambda () (close-app 'settings)) :kind :primary))))
