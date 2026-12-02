(define-module (harbor packages fonts)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix build-system font)
  #:use-module ((guix licenses) #:prefix license:)
  #:export (font-nunito))

(define font-nunito
  (package
    (name "font-nunito")
    (version "3.600")
    (source (local-file "../../../assets/fonts" "nunito" #:recursive? #t))
    (build-system font-build-system)
    (home-page "https://github.com/googlefonts/nunito")
    (synopsis "Nunito, the rounded sans Harbor is set in")
    (description "Nunito Regular, SemiBold and Bold, as Harbor's interface face.")
    (license license:silofl1.1)))
