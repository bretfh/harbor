.PHONY: repl check layers test slow shot desk screen bin eval talk fresh

FOREIGN ?=

SHOT ?= /tmp/
CONFIG ?=

OUT ?= /tmp/harbor-screen.png
PANEL ?= sound
CHORD ?= x
CHORD_SHOWS ?= read
TYPES ?= foot
OUTPUTS ?= 1

PORT ?= 4005
IN_PACKAGE ?= HARBOR/USER
FORM_Q = '$(subst ','\'',$(FORM))'
COMPOSITOR ?= river

GUIX := guix shell --rebuild-cache -m manifest.scm --

ifeq ($(FOREIGN),)
  IN   := $(GUIX) sh -c
  ENV  := LD_LIBRARY_PATH="$$GUIX_ENVIRONMENT/lib" CL_SOURCE_REGISTRY="$$PWD//:$$GUIX_ENVIRONMENT/share/common-lisp//" ASDF_OUTPUT_TRANSLATIONS="/:$$HOME/.cache/common-lisp/harbor/"
  SBCL := sbcl --no-userinit --eval "(require :asdf)"
else
  IN   := sh -c
  ENV  := CL_SOURCE_REGISTRY="$$PWD//" ASDF_OUTPUT_TRANSLATIONS="/:$$HOME/.cache/common-lisp/harbor/"
  SBCL := sbcl --eval "(require :asdf)"
endif

fresh:
	@out="$$HOME/.cache/common-lisp/harbor$(CURDIR)/src/wayland/protocol"; \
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
	$(IN) '$(ENV) $(SBCL) --eval "(asdf:load-system :harbor/all)"'

check: fresh
	$(IN) '$(ENV) $(SBCL) --non-interactive --eval "(asdf:load-system :harbor/all)" >/dev/null 2>&1; $(ENV) $(SBCL) --non-interactive --load bench/check.lisp'

LAYERS ?= harbor/graph harbor/mode harbor/sh harbor/dev harbor/ui harbor/paint harbor/layout harbor/wayland harbor/wm harbor/read harbor/menu harbor/kit harbor/lock harbor/live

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

slow: fresh
	$(IN) '$(ENV) $(SBCL) --non-interactive --load bench/slow.lisp'

test: fresh
	$(IN) '$(ENV) $(SBCL) --non-interactive --eval "(asdf:test-system :harbor)"'

shot: fresh
	$(IN) '$(ENV) HARBOR_SHOT="$(SHOT)" HARBOR_CONFIG="$(CONFIG)" $(SBCL) --non-interactive --load bench/shot.lisp'

desk: fresh
	$(IN) '$(ENV) OUT="$(OUT)" MENU="$(MENU)" MOTION="$(MOTION)" HOVER="$(HOVER)" APP="$(APP)" FOCUS="$(FOCUS)" ACTIVATE="$(ACTIVATE)" SHEET="$(SHEET)" SHOW="$(SHOW)" $(SBCL) --non-interactive --load bench/desk.lisp'

screen: fresh
	$(IN) 'COMPOSITOR=$(COMPOSITOR) CONFIG="$(CONFIG)" PANEL="$(PANEL)" \
	  CHORD="$(CHORD)" CHORD_SHOWS="$(CHORD_SHOWS)" FRAME="$(FRAME)" \
	  TYPES="$(TYPES)" OUTPUTS="$(OUTPUTS)" \
	  sh bench/screen.sh $(OUT)'

bin: fresh
	$(IN) '$(ENV) $(SBCL) --non-interactive --eval "(asdf:load-system :harbor/all)" --eval "(sb-ext:save-lisp-and-die \"harbor\" :executable t :save-runtime-options t :toplevel (function harbor:main))"'
	@echo "wrote ./harbor"

talk:
	$(IN) '$(ENV) PORT="$(PORT)" IN="$(IN_PACKAGE)" FORM=$(FORM_Q) $(SBCL) --non-interactive --load bench/talk.lisp'

eval: fresh
	FORM='$(FORM)' $(IN) '$(ENV) $(SBCL) --disable-debugger --eval "(asdf:load-system :harbor/test)" --eval "(in-package :harbor/test)" --eval "(eval (read-from-string (uiop:getenv \"FORM\")))" --quit'
