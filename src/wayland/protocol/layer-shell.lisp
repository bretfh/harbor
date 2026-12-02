(defpackage #:harbor/wayland/protocol
  (:use #:cl #:wayflan-client #:wayflan-client.xdg-shell))
(in-package #:harbor/wayland/protocol)

(xyz.shunter.wayflan.client.scanner:wl-include
  (asdf:system-relative-pathname
   :harbor/wayland "src/wayland/protocol/wlr-layer-shell-unstable-v1.xml")
  :export t)
