(define-module (harbor packages harbor)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix build-system asdf)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (srfi srfi-13)
  #:use-module (gnu packages)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages linux)
  #:use-module (harbor packages wayflan)
  #:export (harbor %harbor-lisp-inputs))

(define (S name) (specification->package name))

(define %harbor-lisp-inputs
  (append
   (map S (list "sbcl-alexandria" "sbcl-bordeaux-threads" "sbcl-closer-mop"
                "sbcl-cffi" "sbcl-cl-cairo2" "sbcl-cl-xkb" "sbcl-posix-shm"
                "sbcl-slynk"))
   (list sbcl-wayflan)))

(define (harbor-source-select? file stat)
  (not (or (member (basename file) '(".git" ".cache" "systems" "ocicl"))
           (and (string-suffix? "/harbor" file)
                (eq? 'regular (stat:type stat))))))

(define-public harbor
  (package
    (name "harbor")
    (version "0.0.1")
    (source (local-file "../../.." "harbor-source"
                        #:recursive? #t
                        #:select? harbor-source-select?))
    (build-system asdf-build-system/sbcl)
    (outputs '("out" "bin"))
    (arguments
     (list
      #:asd-systems ''("harbor")
      #:tests? #f
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'find-librsvg
            (lambda* (#:key inputs #:allow-other-keys)
              (substitute* "src/paint/svg.lisp"
                (("\"librsvg-2\\.so\\.2\"")
                 (string-append "\"" (search-input-file inputs "lib/librsvg-2.so.2") "\"")))))
          (add-after 'unpack 'find-pam
            (lambda* (#:key inputs #:allow-other-keys)
              (substitute* "src/lock/pam.lisp"
                (("\"libpam\\.so\\.0\"")
                 (string-append "\"" (search-input-file inputs "lib/libpam.so.0") "\"")))))
          (add-after 'unpack 'find-root
            (lambda* (#:key outputs #:allow-other-keys)
              (substitute* "src/ui/files.lisp"
                (("\\(defvar \\*root\\* nil\\)")
                 (format #f "(defvar *root* #p\"~a/share/common-lisp/sbcl/harbor/\")"
                         (assoc-ref outputs "out"))))))
          (add-after 'create-asdf-configuration 'build-program
            (lambda* (#:key outputs #:allow-other-keys)
              (setenv "HOME" "/tmp")
              (build-program (string-append (assoc-ref outputs "bin")
                                            "/bin/harbor")
                             outputs
                             #:dependencies '("harbor/all")
                             #:entry-program '((harbor:main) 0)))))))
    (inputs (append (list cairo libxkbcommon librsvg linux-pam) %harbor-lisp-inputs))
    (home-page "https://github.com/bretfh/harbor")
    (synopsis "A window manager, and the widgets on it")
    (description "Harbor is a Wayland window manager and a widget toolkit in
Common Lisp.  It manages windows through river's window management protocol and
draws its own bars, panels and overlays as the manager's shell surfaces on the
same connection; under a compositor it does not manage it draws them as
layer-shell surfaces instead.  A widget is bound to a value, a value is worked
out from what it read, and a thunk is re-run only when what it read came back
different.")
    (license license:gpl3+)))
