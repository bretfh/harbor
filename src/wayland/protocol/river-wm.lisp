(in-package #:harbor/wayland/protocol)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname
   :harbor/wayland "src/wayland/protocol/river-window-management-v1.xml")
  :export t)
