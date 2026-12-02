(in-package #:harbor/wayland/protocol)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname
   :harbor/wayland "src/wayland/protocol/ext-foreign-toplevel-list-v1.xml")
  :export t)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname
   :harbor/wayland "src/wayland/protocol/ext-image-capture-source-v1.xml")
  :export t)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname
   :harbor/wayland "src/wayland/protocol/ext-image-copy-capture-v1.xml")
  :export t)
