(use-modules (guix profiles) (gnu packages))
(add-to-load-path (string-append (dirname (current-filename)) "/guix"))
(use-modules (harbor packages river) (harbor packages wayflan) (harbor packages fonts))

(concatenate-manifests
 (list (specifications->manifest
        (list "sbcl"

              "coreutils"

              "sway"
              "grim"
              "foot"
              "wtype"
              "cairo"
              "libxkbcommon"
              "librsvg"
              "linux-pam"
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
       (packages->manifest (list river sbcl-wayflan font-nunito))))
