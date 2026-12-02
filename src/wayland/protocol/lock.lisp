(in-package #:harbor/wayland/protocol)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname
   :harbor/wayland "src/wayland/protocol/ext-session-lock-v1.xml")
  :export t)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname
   :harbor/wayland "src/wayland/protocol/ext-idle-notify-v1.xml")
  :export t)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname
   :harbor/wayland "src/wayland/protocol/xdg-decoration-unstable-v1.xml")
  :export t)
