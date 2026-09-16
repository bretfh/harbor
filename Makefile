.PHONY: repl check layers test shot screen bin eval

# Two ways to get what sill needs, and every target works under either. Guix is
# what sill develops against and what plain `make' uses. FOREIGN=1 is for a
# linux without it: ocicl supplies the lisp systems and the system's own package
# manager the C libraries.
#
#   make test              guix
#   make FOREIGN=1 test    ocicl and system libraries
FOREIGN ?=

# where make shot puts its PNGs, and whose config it draws. With no config it
# draws what sill ships:
#   make shot CONFIG=~/.config/sill/init.lisp
SHOT ?= /tmp/
CONFIG ?=

# where make screen puts what it captured, and what it runs against. river asks
# for a window manager and sill is one; sway manages its own and sill is only
# the widgets on top.
OUT ?= /tmp/sill-screen.png
COMPOSITOR ?= river

GUIX := guix shell -m manifest.scm --

ifeq ($(FOREIGN),)
  IN   := $(GUIX) sh -c
  ENV  := LD_LIBRARY_PATH="$$GUIX_ENVIRONMENT/lib" CL_SOURCE_REGISTRY="$$PWD//:$$GUIX_ENVIRONMENT/share/common-lisp//" ASDF_OUTPUT_TRANSLATIONS="/:$$HOME/.cache/common-lisp/sill/"
  # --no-userinit: deps come from guix and this tree only; the user's sbclrc
  # (ocicl runtime, its own source registry) must not leak into sill builds.
  SBCL := sbcl --no-userinit --eval "(require :asdf)"
else
  IN   := sh -c
  ENV  := CL_SOURCE_REGISTRY="$$PWD//" ASDF_OUTPUT_TRANSLATIONS="/:$$HOME/.cache/common-lisp/sill/"
  SBCL := sbcl --eval "(require :asdf)"
endif

repl:
	$(IN) '$(ENV) $(SBCL) --eval "(asdf:load-system :sill/all)"'

# load everything and say so, without running anything
check:
	$(IN) '$(ENV) $(SBCL) --non-interactive --eval "(asdf:load-system :sill/all)" >/dev/null 2>&1; $(ENV) $(SBCL) --non-interactive --load bench/check.lisp'

# the layers sill is built out of, lowest first. each is loaded on its own, in
# an image with nothing else in it: a file that names what is above it will not
# compile here, because the package it names is not loaded.
LAYERS ?= sill/graph sill/sh sill/dev sill/ui sill/paint sill/wayland sill/wm

layers:
	@$(IN) 'out=$$(mktemp); bad=0; \
	  for s in $(LAYERS); do \
	    printf "%-14s " "$$s"; \
	    if $(ENV) $(SBCL) --non-interactive --eval "(asdf:load-system :$$s)" >"$$out" 2>&1; \
	      then echo "alone"; \
	      else echo "NAMES WHAT IS ABOVE IT:"; \
	           grep -E "does not exist|not found|Unhandled|COMPONENT|PACKAGE" "$$out" | head -4; \
	           bad=1; fi; \
	  done; rm -f "$$out"; exit $$bad'

# the fiveam suite. Exits nonzero on failure.
test:
	$(IN) '$(ENV) $(SBCL) --non-interactive --eval "(asdf:test-system :sill)"'

# every surface as a PNG, with no display and no compositor
shot:
	$(IN) '$(ENV) SILL_SHOT="$(SHOT)" SILL_CONFIG="$(CONFIG)" $(SBCL) --non-interactive --load bench/shot.lisp'

# end to end: a compositor, a sill on it, and a capture of what landed on the
# screen. COMPOSITOR=river makes sill the window manager as well.
screen:
	$(IN) 'COMPOSITOR=$(COMPOSITOR) sh bench/screen.sh $(OUT)'

# one executable
bin:
	$(IN) '$(ENV) $(SBCL) --non-interactive --eval "(asdf:load-system :sill/all)" --eval "(sb-ext:save-lisp-and-die \"sill\" :executable t :save-runtime-options t :toplevel (function sill:main))"'
	@echo "wrote ./sill"

# evaluate one form in an image with the test system loaded, in SILL/TEST, with
# the debugger left on so a fault prints its backtrace: make eval FORM='(...)'
eval:
	FORM='$(FORM)' $(IN) '$(ENV) $(SBCL) --disable-debugger --eval "(asdf:load-system :sill/test)" --eval "(in-package :sill/test)" --eval "(eval (read-from-string (uiop:getenv \"FORM\")))" --quit'
