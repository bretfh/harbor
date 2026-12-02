(define-module (harbor packages wayflan)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (gnu packages lisp-xyz)
  #:export (sbcl-wayflan))

(define-public sbcl-wayflan
  (package
    (inherit (@ (gnu packages lisp-xyz) sbcl-wayflan))
    (source
     (origin
       (inherit (package-source (@ (gnu packages lisp-xyz) sbcl-wayflan)))
       (modules '((guix build utils)))
       (snippet
        #~(begin
            (substitute* "src/client/client.lisp"
              (("\\(car \\(or \\(find value table :key #'cdr :test #'=\\)")
               "(car (or (find value table :key #'cdr :test #'=) (cons value value)")
              (("`\\(when id ,\\|@\\|\\)")
               "`(when (plusp id) ,|@|)")
              (("check-type proxy ,interface")
               "progn (when (typep proxy 'wl-destroyed-proxy) (setf proxy nil)) (check-type proxy (or null ,interface))")
              (("^        \\(%dispatch-event")
               "        (unless (typep sender 'wl-destroyed-proxy) (%dispatch-event")
              (("^          sender \\(%read-event sender opcode buffer\\)\\)\\)\\)\\)")
               "          sender (%read-event sender opcode buffer))))))"))
            (substitute* "src/wire.lisp"
              (("\\(cffi:foreign-string-to-lisp")
               "(if (< nul-length 2) (and (plusp nul-length) \"\") (cffi:foreign-string-to-lisp")
              (("^        :encoding :utf-8\\)")
               "        :encoding :utf-8))"))
            (substitute* "src/conditions.lisp"
              (("\\(format s \"~A: ~A\" c \\(xyz.shunter.wayflan.ffi:strerror s\\)\\)")
               "(format s \"~A: ~A\" (slot-value c '%summary) (xyz.shunter.wayflan.ffi:strerror (slot-value c '%errno)))"))))))))
