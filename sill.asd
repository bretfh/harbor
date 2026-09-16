(asdf:defsystem #:sill/graph
                :description "Values, what is worked out from them, and what is
told when one moves"
                :depends-on (#:bordeaux-threads)
                :serial t
                :pathname "src/graph/"
                :components ((:file "value") (:file "pool")
                             (:file "derived") (:file "watch")))

(asdf:defsystem #:sill/key
                :description "What a chord is called"
                :depends-on (#:uiop)
                :serial t
                :pathname "src/key/"
                :components ((:file "key")))

(asdf:defsystem #:sill/mode
                :description "Modes: what a chord does here, and what a value
is here, looked for in a mode and then in what it was derived from"
                :depends-on (#:sill/graph #:sill/key #:closer-mop)
                :serial t
                :pathname "src/mode/"
                :components ((:file "mode")))

(asdf:defsystem #:sill/sh
                :description "Running something, and hearing a program that
keeps talking"
                :depends-on (#:sill/graph #:uiop)
                :serial t
                :pathname "src/sh/"
                :components ((:file "run") (:file "stream")))

(asdf:defsystem #:sill/dev
                :description "The machine's own things: what each answers, and
which way of answering it this machine has"
                :depends-on (#:sill/sh #:closer-mop (:require #:sb-posix))
                :serial t
                :pathname "src/dev/"
                :components ((:file "device") (:file "audio") (:file "screen")
                             (:file "power") (:file "net") (:file "media")
                             (:file "clip") (:file "clock") (:file "sys")
                             (:file "env")))

(asdf:defsystem #:sill/ui
                :description "Widgets, what they are painted with, and the
surfaces they are declared on"
                :depends-on (#:sill/graph #:sill/key #:closer-mop #:alexandria #:uiop)
                :serial t
                :pathname "src/ui/"
                :components ((:file "widget") (:file "face")
                             (:file "style") (:file "sheet") (:file "layout")
                             (:file "hit") (:file "build") (:file "surface")
                             (:file "confirm")))

(asdf:defsystem #:sill/paint
                :description "The cairo a widget is painted on, and the same
without a screen to put it on"
                :depends-on (#:sill/ui #:cl-cairo2)
                :serial t
                :pathname "src/paint/"
                :components ((:file "canvas") (:file "shot")))

(asdf:defsystem #:sill/wayland
                :description "The display a surface is put on"
                :depends-on (#:sill/paint #:cl-cairo2 #:wayflan-client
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
                                       (:file "layer-shell")
                                       (:file "river-wm")
                                       (:file "river-xkb")
                                       (:file "river-layer-shell")))
                             (:file "display") (:file "pump") (:file "shell")
                             (:file "input") (:file "pane") (:file "screen")
                             (:file "hands")))

(asdf:defsystem #:sill/wm
                :description "One window manager: where the windows go, and
which chords the compositor hands over"
                :depends-on (#:sill/wayland #:sill/mode #:closer-mop)
                :serial t
                :pathname "src/wm/"
                :components ((:file "arrange") (:file "chords")
                             (:file "wm") (:file "screen")))

(asdf:defsystem #:sill/live
                :description "The running window manager, open to an editor"
                :depends-on (#:sill/wayland #:slynk)
                :serial t
                :pathname "src/live/"
                :components ((:file "live")))

(asdf:defsystem #:sill/desk
                :description "A bar along one edge, and the panels it opens"
                :depends-on (#:sill/ui #:sill/dev #:sill/wm)
                :serial t
                :pathname "src/desk/"
                :components ((:file "bar") (:file "panels")))

(asdf:defsystem #:sill
                :description "A window manager, and the widgets on it"
                :author "Bret Horne"
                :license "GPL"
                :version "0.0.1"
                :depends-on (#:sill/wm #:sill/dev #:sill/desk #:sill/live)
                :serial t
                :pathname "src/sill/"
                :components ((:file "user") (:file "config") (:file "boot"))
                :in-order-to ((asdf:test-op (asdf:test-op #:sill/test))))

(asdf:defsystem #:sill/all
                :description "Every system sill ships"
                :depends-on (#:sill))

(asdf:defsystem #:sill/test
                :depends-on (#:sill/all #:fiveam)
                :serial t
                :pathname "tests/"
                :components ((:file "suite") (:file "graph") (:file "ui") (:file "dev")
                             (:file "mode") (:file "wm"))
                :perform (asdf:test-op (o c)
                           (uiop:symbol-call :sill/test :run-them)))
