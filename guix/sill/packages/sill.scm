(define-module (sill packages sill)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix build-system asdf)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (srfi srfi-13)
  #:use-module (gnu packages)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages xdisorg)
  #:use-module (sill packages wayflan)
  #:export (sill %sill-lisp-inputs))

(define (S name) (specification->package name))

(define %sill-lisp-inputs
  (append
   (map S (list "sbcl-alexandria" "sbcl-bordeaux-threads" "sbcl-closer-mop"
                "sbcl-cffi" "sbcl-cl-cairo2" "sbcl-cl-xkb" "sbcl-posix-shm"
                "sbcl-slynk"))
   (list sbcl-wayflan)))

(define (sill-source-select? file stat)
  (not (or (member (basename file) '(".git" ".cache" "systems" "ocicl"))
           (and (string-suffix? "/sill" file)
                (eq? 'regular (stat:type stat))))))

(define-public sill
  (package
    (name "sill")
    (version "0.0.1")
    (source (local-file "../../.." "sill-source"
                        #:recursive? #t
                        #:select? sill-source-select?))
    (build-system asdf-build-system/sbcl)
    (outputs '("out" "bin"))
    (arguments
     (list
      #:asd-systems ''("sill")
      #:tests? #f
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'create-asdf-configuration 'build-program
            (lambda* (#:key outputs #:allow-other-keys)
              (setenv "HOME" "/tmp")
              (build-program (string-append (assoc-ref outputs "bin")
                                            "/bin/sill")
                             outputs
                             #:dependencies '("sill/all")
                             #:entry-program '((sill:main) 0)))))))
    (inputs (append (list cairo libxkbcommon) %sill-lisp-inputs))
    (home-page "https://github.com/bretfh/sill")
    (synopsis "A window manager, and the widgets on it")
    (description "Sill is a Wayland window manager and a widget toolkit in
Common Lisp.  It manages windows through river's window management protocol and
draws bars, panels and overlays as layer-shell surfaces on the same connection.
A widget is bound to a value, a value is worked out from what it read, and a
thunk is re-run only when what it read came back different.")
    (license license:gpl3+)))
