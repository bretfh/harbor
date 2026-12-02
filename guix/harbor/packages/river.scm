(define-module (harbor packages river)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module (guix build-system zig)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages wm)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages xorg)
  #:use-module (gnu packages zig)
  #:use-module ((gnu packages zig-xyz) #:prefix upstream:)
  #:export (river
            zig-aro
            zig-translate-c
            zig-wayland
            zig-wlroots
            zig-xkbcommon))

(define (codeberg owner repo version commit hash)
  (origin
    (method git-fetch)
    (uri (git-reference
          (url (string-append "https://codeberg.org/" owner "/" repo))
          (commit commit)))
    (file-name (git-file-name repo version))
    (sha256 (base32 hash))))

(define zig-aro
  (package
    (name "zig-aro")
    (version "0.0.0-1bf978f")
    (source (codeberg "ifreund" "arocc" version
                      "1bf978f1e63d4fe66a90b6637ba709e9abc3c854"
                      "1q6pmyndck5alz49m5b06mlksizmma7nnaambjlwprl3fw6yjcjj"))
    (build-system zig-build-system)
    (arguments (list #:zig zig-0.16 #:skip-build? #t))
    (synopsis "C compiler frontend in Zig")
    (description "Aro is a C compiler frontend written in Zig, used by
translate-c for C-to-Zig translation.")
    (home-page "https://codeberg.org/ifreund/arocc")
    (license license:expat)))

(define zig-translate-c
  (package
    (name "zig-translate-c")
    (version "0.0.0-6457010")
    (source (codeberg "ifreund" "translate-c" version
                      "64570104eeed461dc221e77574cd3f1c5b7eb974"
                      "1wqpxziybsrr4az5178l7p79fhx9dy9z4n0x7wwwpicmfz8x62b5"))
    (build-system zig-build-system)
    (arguments (list #:zig zig-0.16 #:skip-build? #t))
    (propagated-inputs (list zig-aro))
    (synopsis "Standalone C-to-Zig translation")
    (description "The translate-c implementation extracted from the Zig
compiler as a standalone package.")
    (home-page "https://codeberg.org/ifreund/translate-c")
    (license license:expat)))

(define zig-wayland
  (package
    (inherit upstream:zig-wayland)
    (version "0.6.0")
    (source (codeberg "ifreund" "zig-wayland" version "v0.6.0"
                      "10chjkhahkjpl9wn308qdasa955rnipsmlrzp3wryl2rv16chvyy"))
    (arguments (list #:zig zig-0.16 #:skip-build? #t))))

(define zig-xkbcommon
  (package
    (inherit upstream:zig-xkbcommon)
    (version "0.4.0")
    (source (codeberg "ifreund" "zig-xkbcommon" version "v0.4.0"
                      "18cjrv4gzyihs6cvr1djkb74lj76yn84p65s71ihp11fywzjc2fd"))
    (arguments (list #:zig zig-0.16 #:skip-build? #t))))

(define zig-wlroots
  (package
    (inherit upstream:zig-wlroots)
    (version "0.20.1-c183af1")
    (source (codeberg "ifreund" "zig-wlroots" version
                      "c183af18ae35dd5fb3dde709697c8f84bb1dc7f3"
                      "0r86nksxjr5h7vi3gj0dyjivkmp24p0z8avhdgdascj1aqjfnqvc"))
    (arguments (list #:zig zig-0.16 #:skip-build? #t))
    (propagated-inputs
     (list wlroots upstream:zig-pixman zig-wayland zig-xkbcommon))))

(define %dependencies
  '(("pixman" . "zig-pixman")
    ("wayland" . "zig-wayland")
    ("wlroots" . "zig-wlroots")
    ("xkbcommon" . "zig-xkbcommon")
    ("translate_c" . "zig-translate-c")))

(define %river-xwayland-move-resize
  (local-file (search-path %load-path
                           "harbor/packages/patches/river-xwayland-move-resize.patch")
              "river-xwayland-move-resize.patch"))

(define %river-xwayland-restack
  (local-file (search-path %load-path
                           "harbor/packages/patches/river-xwayland-restack.patch")
              "river-xwayland-restack.patch"))

(define %river-xwayland-reclaim-focus
  (local-file (search-path %load-path
                           "harbor/packages/patches/river-xwayland-reclaim-focus.patch")
              "river-xwayland-reclaim-focus.patch"))

(define river
  (package
    (inherit upstream:river)
    (name "river")
    (version "0.5.1")
    (source (origin
              (inherit (codeberg "river" "river" version "v0.5.1"
                                 "0f9xxk7bn8iq8zn14bf9sasd8imnm9yhb84arvm29i8nk5jiqynj"))
              (patches (list %river-xwayland-move-resize %river-xwayland-restack
                             %river-xwayland-reclaim-focus))))
    (arguments
     (list #:zig zig-0.16
           #:install-source? #f
           #:zig-release-type "safe"
           #:zig-build-flags #~(list "-Dpie" "-Dxwayland")
           #:phases
           #~(modify-phases %standard-phases
               (add-after 'unpack 'fix-path
                 (lambda _
                   (substitute* "build.zig"
                     (("/bin/sh") (which "sh")))))
               (add-after 'unpack 'name-dependencies-as-inputs
                 (lambda _
                   (for-each
                    (lambda (pair)
                      (substitute* "build.zig.zon"
                        (((string-append "\\." (car pair) " = "))
                         (string-append ".@\"" (cdr pair) "\" = "))))
                    '#$%dependencies)))
               (add-before 'build 'name-dependencies-as-river-does
                 (lambda _
                   (for-each
                    (lambda (pair)
                      (substitute* "build.zig.zon"
                        (((string-append "\\.@\"" (cdr pair) "\" = "))
                         (string-append "." (car pair) " = "))))
                    '#$%dependencies)))
               (add-before 'build 'emit-system-cflags
                 (lambda _
                   (setenv "PKG_CONFIG_ALLOW_SYSTEM_CFLAGS" "1")))
               (add-after 'install 'install-wayland-session
                 (lambda _
                   (let ((sessions (string-append #$output
                                                  "/share/wayland-sessions")))
                     (mkdir-p sessions)
                     (install-file "contrib/river.desktop" sessions)))))))
    (inputs
     (list eudev libevdev libinput-minimal
           upstream:zig-pixman zig-wayland zig-wlroots zig-xkbcommon
           zig-translate-c))))
