(use-modules (guix profiles) (gnu packages))
(add-to-load-path (string-append (dirname (current-filename)) "/guix"))
(use-modules (sill packages river) (sill packages wayflan))

(concatenate-manifests
 (list (specifications->manifest
        (list "sbcl"
              ;; bench/screen.sh: a compositor to be, or to sit on, a capture
              ;; of what landed, a client to place and keys to send it
              "sway"
              "grim"
              "foot"
              "wtype"
              "cairo"
              "libxkbcommon"
              "gcc-toolchain"
              "pkg-config"
              "sbcl-alexandria"
              "sbcl-bordeaux-threads"
              "sbcl-cffi"
              "sbcl-cl-cairo2"
              "sbcl-cl-colors2"
              "sbcl-cl-colors"
              "sbcl-cl-xkb"
              "sbcl-closer-mop"
              "sbcl-global-vars"
              "sbcl-trivial-backtrace"
              "sbcl-fiveam"
              "sbcl-posix-shm"
              "sbcl-slynk"
              "sbcl-plump"
              "sbcl-array-utils"
              "sbcl-documentation-utils"
              "sbcl-trivial-indent"
              "sbcl-cl-change-case"
              "sbcl-trivial-features"
              "sbcl-trivial-garbage"
              "sbcl-trivial-gray-streams"
              "sbcl-babel"
              "sbcl-cl-ppcre"
              "sbcl-split-sequence"
              "sbcl-metabang-bind"
              "sbcl-let-plus"
              "sbcl-anaphora"
              "sbcl-cl-utilities"
              "sbcl-net.didierverna.asdf-flv"))
       (packages->manifest (list river-0.4 sbcl-wayflan))))
