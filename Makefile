.PHONY: repl check layers test shot screen bin eval talk fresh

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
# the widgets on top. CONFIG is whose desktop it brings up, and PANEL and CHORD
# are that config's own names: which surface the run asks for, and which chord
# it presses and what that chord should put up.
#
#   make screen CONFIG=~/dots/users/bfh/sill/init.lisp PANEL=audio CHORD=w CHORD_SHOWS=ctl
OUT ?= /tmp/sill-screen.png
PANEL ?= sound
CHORD ?= w
CHORD_SHOWS ?= windows

# make talk: where a running sill is listening, and what to say to it
PORT ?= 4005
IN_PACKAGE ?= SILL/USER
FORM_Q = '$(subst ','\'',$(FORM))'
COMPOSITOR ?= river

# --rebuild-cache: the manifest's own package definitions (river, the patched
# wayflan) change on disk without manifest.scm's mtime moving, and the cached
# profile would serve a stale build of them.
GUIX := guix shell --rebuild-cache -m manifest.scm --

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

# The bindings under src/wayland/protocol are generated from the xml beside
# them at compile time, and asdf only watches the lisp file. A river bump
# brings new xml, and stale bindings against a newer compositor is a wayland
# protocol error at the first event it does not know. So: any fasl older than
# the xml it was generated from goes, and nothing else does.
fresh:
	@out="$$HOME/.cache/common-lisp/sill$(CURDIR)/src/wayland/protocol"; \
	  for xml in src/wayland/protocol/*.xml; do \
	    for fasl in "$$out"/*.fasl; do \
	      [ -e "$$fasl" ] || continue; \
	      if [ "$$xml" -nt "$$fasl" ]; then \
	        echo "$$(basename $$xml) is newer than the bindings; rebuilding them"; \
	        rm -f "$$out"/*.fasl; break 2; \
	      fi; \
	    done; \
	  done

repl: fresh
	$(IN) '$(ENV) $(SBCL) --eval "(asdf:load-system :sill/all)"'

# load everything and say so, without running anything
check: fresh
	$(IN) '$(ENV) $(SBCL) --non-interactive --eval "(asdf:load-system :sill/all)" >/dev/null 2>&1; $(ENV) $(SBCL) --non-interactive --load bench/check.lisp'

# the layers sill is built out of, lowest first. each is loaded on its own, in
# an image with nothing else in it: a file that names what is above it will not
# compile here, because the package it names is not loaded.
LAYERS ?= sill/graph sill/mode sill/sh sill/dev sill/ui sill/paint sill/wayland sill/wm sill/read sill/live

layers: fresh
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
test: fresh
	$(IN) '$(ENV) $(SBCL) --non-interactive --eval "(asdf:test-system :sill)"'

# every surface as a PNG, with no display and no compositor
shot: fresh
	$(IN) '$(ENV) SILL_SHOT="$(SHOT)" SILL_CONFIG="$(CONFIG)" $(SBCL) --non-interactive --load bench/shot.lisp'

# end to end: a compositor, a sill on it, and a capture of what landed on the
# screen. COMPOSITOR=river makes sill the window manager as well.
screen: fresh
	$(IN) 'COMPOSITOR=$(COMPOSITOR) CONFIG="$(CONFIG)" PANEL="$(PANEL)" \
	  CHORD="$(CHORD)" CHORD_SHOWS="$(CHORD_SHOWS)" FRAME="$(FRAME)" \
	  sh bench/screen.sh $(OUT)'

# one executable
bin: fresh
	$(IN) '$(ENV) $(SBCL) --non-interactive --eval "(asdf:load-system :sill/all)" --eval "(sb-ext:save-lisp-and-die \"sill\" :executable t :save-runtime-options t :toplevel (function sill:main))"'
	@echo "wrote ./sill"

# say one form to a sill that is already running, the way an editor would:
#   make talk FORM='(refresh)'
talk:
	$(IN) '$(ENV) PORT="$(PORT)" IN="$(IN_PACKAGE)" FORM=$(FORM_Q) $(SBCL) --non-interactive --load bench/talk.lisp'

# evaluate one form in an image with the test system loaded, in SILL/TEST, with
# the debugger left on so a fault prints its backtrace: make eval FORM='(...)'
eval: fresh
	FORM='$(FORM)' $(IN) '$(ENV) $(SBCL) --disable-debugger --eval "(asdf:load-system :sill/test)" --eval "(in-package :sill/test)" --eval "(eval (read-from-string (uiop:getenv \"FORM\")))" --quit'
