(in-package #:sill/wayland/protocol)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname
   :sill/wayland "src/wayland/protocol/river-window-management-v1.xml")
  :export t)
