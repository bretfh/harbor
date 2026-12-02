(asdf:defsystem #:harbor/graph
  :description "Places, what is worked out from them, and what is told when
one moves"
  :depends-on (#:bordeaux-threads)
  :serial t
  :pathname "src/graph/"
  :components ((:file "graph") (:file "watch")))

(asdf:defsystem #:harbor/mode
  :description "Modes: what a chord is called, what it does here, and what a
value is here, looked for in a mode and then in what it was derived from"
  :depends-on (#:harbor/graph #:closer-mop #:uiop)
  :serial t
  :pathname "src/mode/"
  :components ((:file "key") (:file "mode")))

(asdf:defsystem #:harbor/sh
  :description "Running something, and hearing a program that keeps talking"
  :depends-on (#:harbor/graph #:uiop)
  :serial t
  :pathname "src/sh/"
  :components ((:file "sh")))

(asdf:defsystem #:harbor/dev
  :description "The machine's own things: what each answers, and which way of
answering it this machine has"
  :depends-on (#:harbor/sh #:closer-mop (:require #:sb-posix))
  :serial t
  :pathname "src/dev/"
  :components ((:file "device") (:file "audio") (:file "screen")
               (:file "power") (:file "net") (:file "media")
               (:file "clip") (:file "clock") (:file "sys") (:file "apps")
               (:file "env") (:file "gnome")))

(asdf:defsystem #:harbor/ui
  :description "Widgets, what they are painted with, and the surfaces they are
declared on"
  :depends-on (#:harbor/graph #:closer-mop #:alexandria #:uiop)
  :serial t
  :pathname "src/ui/"
  :components ((:file "widget") (:file "files") (:file "theme") (:file "style")
               (:file "layout") (:file "surface")))

(asdf:defsystem #:harbor/paint
  :description "The cairo a widget is painted on, and the same without a screen
to put it on"
  :depends-on (#:harbor/ui #:cl-cairo2 #:cffi)
  :serial t
  :pathname "src/paint/"
  :components ((:file "paint") (:file "svg")))

(asdf:defsystem #:harbor/wayland
  :description "The display a surface is put on"
  :depends-on (#:harbor/paint #:cl-cairo2 #:wayflan-client
               #:posix-shm #:cl-xkb #:cffi)
  :serial t
  :pathname "src/wayland/"
  :components ((:module "protocol"
                        :serial t
                        :components
                        ((:static-file "wlr-layer-shell-unstable-v1.xml")
                         (:static-file "river-window-management-v1.xml")
                         (:static-file "river-xkb-bindings-v1.xml")
                         (:static-file "river-layer-shell-v1.xml")
                         (:static-file "ext-foreign-toplevel-list-v1.xml")
                         (:static-file "ext-image-capture-source-v1.xml")
                         (:static-file "ext-image-copy-capture-v1.xml")
                         (:static-file "tablet-v2.xml")
                         (:static-file "cursor-shape-v1.xml")
                         (:static-file "ext-session-lock-v1.xml")
                         (:static-file "ext-idle-notify-v1.xml")
                         (:static-file "xdg-decoration-unstable-v1.xml")
                         (:file "layer-shell")
                         (:file "river-wm")
                         (:file "river-xkb")
                         (:file "river-layer-shell")
                         (:file "capture")
                         (:file "cursor")
                         (:file "lock")))
               (:file "display") (:file "shell")
               (:file "input") (:file "pane") (:file "screen")))

(asdf:defsystem #:harbor/layout
  :description "Where the windows go: rects, and what a layout makes of them"
  :depends-on (#:harbor/graph)
  :serial t
  :pathname "src/layout/"
  :components ((:file "layout") (:file "tiles")))

(asdf:defsystem #:harbor/wm
  :description "One window manager: where the windows go, and which chords the
compositor hands over"
  :depends-on (#:harbor/wayland #:harbor/layout #:harbor/mode #:closer-mop)
  :serial t
  :pathname "src/wm/"
  :components ((:file "package") (:file "hook") (:file "chords")
               (:file "manager") (:file "window") (:file "output")
               (:file "seat") (:file "space") (:file "manage") (:file "decoration")
               (:file "command") (:file "capture") (:file "activate")
               (:file "wm")))

(asdf:defsystem #:harbor/read
  :description "Reading a line with completion: a surface that holds the
keyboard, and a list that filters as you type"
  :depends-on (#:harbor/ui #:harbor/mode #:harbor/wayland)
  :serial t
  :pathname "src/read/"
  :components ((:file "match") (:file "line") (:file "read") (:file "keys")))

(asdf:defsystem #:harbor/menu
  :description "Popup menus"
  :depends-on (#:harbor/ui #:harbor/mode #:harbor/wm)
  :serial t
  :pathname "src/menu/"
  :components ((:file "menu")))

(asdf:defsystem #:harbor/kit
  :description "The controls Harbor apps are made of"
  :depends-on (#:harbor/ui #:harbor/mode #:harbor/read #:harbor/dev)
  :serial t
  :pathname "src/kit/"
  :components ((:file "package") (:file "setting") (:file "theme") (:file "styles")
               (:file "app") (:file "controls") (:file "sheet")))

(asdf:defsystem #:harbor/lock
  :description "Locking the session, and opening it again"
  :depends-on (#:harbor/ui #:harbor/wayland #:harbor/read #:harbor/mode #:cffi)
  :serial t
  :pathname "src/lock/"
  :components ((:file "package") (:file "pam") (:file "lock")))

(asdf:defsystem #:harbor/live
  :description "The running window manager, open to an editor"
  :depends-on (#:harbor/wayland #:slynk)
  :serial t
  :pathname "src/live/"
  :components ((:file "live")))

(asdf:defsystem #:harbor
  :description "A window manager, and the widgets on it"
  :author "Bret Horne"
  :license "GPL"
  :version "0.0.1"
  :depends-on (#:harbor/wm #:harbor/dev #:harbor/paint #:harbor/read #:harbor/menu #:harbor/kit #:harbor/lock #:harbor/live
               #:bordeaux-threads)
  :serial t
  :pathname "src/harbor/"
  :components ((:file "harbor"))
  :in-order-to ((asdf:test-op (asdf:test-op #:harbor/test))))

(asdf:defsystem #:harbor/all
  :description "Every system harbor ships"
  :depends-on (#:harbor))

(asdf:defsystem #:harbor/test
  :depends-on (#:harbor/all #:fiveam)
  :serial t
  :pathname "tests/"
  :components ((:file "suite") (:file "graph") (:file "sh") (:file "ui")
               (:file "dev") (:file "mode") (:file "layout") (:file "wm")
               (:file "read") (:file "kit"))
  :perform (asdf:test-op (o c)
             (uiop:symbol-call :harbor/test :run-them)))
