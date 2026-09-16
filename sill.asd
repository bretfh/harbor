(asdf:defsystem #:sill/graph
                :description "Values, what is worked out from them, and what is
told when one moves"
                :depends-on (#:bordeaux-threads)
                :serial t
                :pathname "src/graph/"
                :components ((:file "value") (:file "pool")
                             (:file "derived") (:file "watch")))

(asdf:defsystem #:sill/ui
                :description "Widgets, what they are painted with, and the
surfaces they are declared on"
                :depends-on (#:sill/graph #:closer-mop #:alexandria #:uiop)
                :serial t
                :pathname "src/ui/"
                :components ((:file "widget") (:file "key") (:file "face")
                             (:file "style") (:file "sheet") (:file "layout")
                             (:file "hit") (:file "build") (:file "surface")))

(asdf:defsystem #:sill
                :description "A window manager, and the widgets on it"
                :author "Bret Horne"
                :license "GPL"
                :version "0.0.1"
                :depends-on (#:sill/ui)
                :in-order-to ((asdf:test-op (asdf:test-op #:sill/test))))

(asdf:defsystem #:sill/all
                :description "Every system sill ships"
                :depends-on (#:sill))

(asdf:defsystem #:sill/test
                :depends-on (#:sill/all #:fiveam)
                :serial t
                :pathname "tests/"
                :components ((:file "suite") (:file "graph") (:file "ui"))
                :perform (asdf:test-op (o c)
                           (uiop:symbol-call :sill/test :run-them)))
