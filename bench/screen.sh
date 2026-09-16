#!/bin/sh
# Sill end to end, with no display of your own: a headless compositor, one sill
# on it, and grim's PNG of what landed on the screen.
#
#   guix shell -m manifest.scm -- sh bench/screen.sh /tmp/sill-screen.png
set -eu

out=${1:-/tmp/sill-screen.png}
# sway manages its own windows; river asks for a manager, and sill is one.
compositor=${COMPOSITOR:-river}
config=${CONFIG:-}
run=$(mktemp -d)
export XDG_RUNTIME_DIR="$run"
export WLR_BACKENDS=headless
export WLR_LIBINPUT_NO_DEVICES=1
export WLR_RENDERER=pixman

env="LD_LIBRARY_PATH=$GUIX_ENVIRONMENT/lib \
CL_SOURCE_REGISTRY=$PWD//:$GUIX_ENVIRONMENT/share/common-lisp// \
ASDF_OUTPUT_TRANSLATIONS=/:$HOME/.cache/common-lisp/sill/"

cleanup() {
  [ -n "${sill:-}" ] && kill "$sill" 2>/dev/null || true
  [ -n "${wm:-}" ] && kill "$wm" 2>/dev/null || true
  rm -rf "$run"
}
trap cleanup EXIT

case "$compositor" in
  sway)
    printf 'output HEADLESS-1 resolution 1280x720\n' > "$run/config"
    sway -c "$run/config" >"$run/wm.log" 2>&1 & ;;
  river)
    printf '#!/bin/sh\nsleep 3600\n' > "$run/config"
    chmod +x "$run/config"
    river -c "$run/config" >"$run/wm.log" 2>&1 & ;;
  *) echo "no compositor called $compositor"; exit 1 ;;
esac
wm=$!

n=0
while :; do
  found=$(ls "$run" 2>/dev/null | command grep '^wayland-[0-9]*$' | head -1 || true)
  [ -n "$found" ] && break
  n=$((n + 1))
  [ "$n" -gt 100 ] && { echo "the compositor did not come up:"; cat "$run/wm.log"; exit 1; }
  sleep 0.1
done
export WAYLAND_DISPLAY="$found"
echo "the compositor is up on $WAYLAND_DISPLAY"

if [ -n "$config" ]; then
  boot="(sill:boot :config \"$config\")"
else
  boot='(sill:boot :config (asdf:system-relative-pathname :sill "examples/init.lisp"))'
fi

env $env sbcl --dynamic-space-size 2048 --noinform --no-userinit \
  --eval '(require :asdf)' \
  --eval '(handler-bind ((warning (function muffle-warning))) (asdf:load-system :sill/all))' \
  --eval "$boot" \
  --eval '(sb-sys:enable-interrupt sb-unix:sigusr1 (lambda (&rest r) (declare (ignore r)) (setf (sill/graph:held (sill/ui:shown (sill/ui:surface "sound"))) t)))' \
  --eval '(loop (sleep 60))' >"$run/sill.log" 2>&1 &
sill=$!

n=0
while ! command grep -q "is up" "$run/sill.log" 2>/dev/null; do
  n=$((n + 1))
  [ "$n" -gt 300 ] && { echo "sill did not come up:"; tail -30 "$run/sill.log"; exit 1; }
  sleep 0.2
done
sleep 2

grim "$out" || { echo "grim said no"; tail -20 "$run/sill.log"; exit 1; }
echo "wrote $out"

# and again, after something a widget was bound to moves: the panel is asked
# for by writing where it is held, which is the same path a click takes.
env $env sbcl --noinform --no-userinit --non-interactive \
  --eval '(require :asdf)' \
  --eval '(handler-bind ((warning (function muffle-warning))) (asdf:load-system :sill))' \
  >/dev/null 2>&1 || true
kill -USR1 "$sill" 2>/dev/null || true
n=0
while ! command grep -q "sound is up" "$run/sill.log" 2>/dev/null; do
  n=$((n + 1))
  [ "$n" -gt 100 ] && { echo "the panel never came up:"; tail -20 "$run/sill.log"; break; }
  sleep 0.2
done
sleep 1
grim "${out%.png}-panel.png" && echo "wrote ${out%.png}-panel.png"

echo "--- sill"
command grep -a -v '^;' "$run/sill.log" | command grep -a -vE '^( |$)' | tail -20
