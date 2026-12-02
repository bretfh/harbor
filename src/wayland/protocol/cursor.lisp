(in-package #:harbor/wayland/protocol)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname :harbor/wayland "src/wayland/protocol/tablet-v2.xml")
  :export t)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname :harbor/wayland "src/wayland/protocol/cursor-shape-v1.xml")
  :export t)
