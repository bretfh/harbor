#!/bin/sh
set -eu

out=${1:-/tmp/harbor-screen.png}
compositor=${COMPOSITOR:-river}
config=${CONFIG:-}
panel=${PANEL:-sound}
chord=${CHORD:-w}
chord_shows=${CHORD_SHOWS:-windows}
TYPES=${TYPES:-foot}
run=$(mktemp -d)
export XDG_RUNTIME_DIR="$run"
export WLR_BACKENDS=headless
export WLR_HEADLESS_OUTPUTS=${OUTPUTS:-1}
export WLR_LIBINPUT_NO_DEVICES=1
export WLR_RENDERER=pixman

env="LD_LIBRARY_PATH=$GUIX_ENVIRONMENT/lib \
CL_SOURCE_REGISTRY=$PWD//:$GUIX_ENVIRONMENT/share/common-lisp// \
ASDF_OUTPUT_TRANSLATIONS=/:$HOME/.cache/common-lisp/harbor/"
[ -n "${FRAME:-}" ] && env="$env HARBOR_FRAME_DUMP=$FRAME"

cleanup() {
  [ -n "${harbor:-}" ] && kill "$harbor" 2>/dev/null || true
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
    river -log-level debug -c "$run/config" >"$run/wm.log" 2>&1 & ;;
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
  boot="(harbor:boot :config \"$config\")"
else
  export XDG_CONFIG_HOME="$run/no-config"
  boot='(harbor:boot)'
fi

env $env sbcl --dynamic-space-size 2048 --noinform --no-userinit \
  --eval '(require :asdf)' \
  --eval '(handler-bind ((warning (function muffle-warning))) (asdf:load-system :harbor/all))' \
  --eval '(setf sb-ext:*invoke-debugger-hook* (lambda (c h) (declare (ignore h)) (format t "~&BOOM: ~a~%" c) (sb-debug:print-backtrace :count 30) (finish-output) (sb-thread:abort-thread)))' \
  --eval "$boot" \
  --eval "(sb-sys:enable-interrupt sb-unix:sigusr1 (lambda (&rest r) (declare (ignore r)) (harbor/ui:show \"$panel\")))" \
  --eval '(loop (sleep 60))' >"$run/harbor.log" 2>&1 &
harbor=$!

n=0
while ! command grep -q "is up" "$run/harbor.log" 2>/dev/null; do
  n=$((n + 1))
  [ "$n" -gt 300 ] && { echo "harbor did not come up:"; tail -30 "$run/harbor.log"; exit 1; }
  sleep 0.2
done
sleep 2

foot -e sh -c 'cat' >/dev/null 2>&1 &
foot -e sh -c 'cat' >/dev/null 2>&1 &
sleep 4

grim "$out" || { echo "grim said no"; tail -20 "$run/harbor.log"; exit 1; }
echo "wrote $out"

env $env sbcl --noinform --no-userinit --non-interactive \
  --eval '(require :asdf)' \
  --eval '(handler-bind ((warning (function muffle-warning))) (asdf:load-system :harbor))' \
  >/dev/null 2>&1 || true
kill -USR1 "$harbor" 2>/dev/null || true
n=0
while ! command grep -q "$panel is up" "$run/harbor.log" 2>/dev/null; do
  n=$((n + 1))
  [ "$n" -gt 100 ] && { echo "the panel never came up:"; tail -20 "$run/harbor.log"; break; }
  sleep 0.2
done
sleep 1
grim "${out%.png}-panel.png" && echo "wrote ${out%.png}-panel.png"

if [ "$compositor" = river ] && command -v wtype >/dev/null 2>&1; then
  wtype -M logo -k "$chord" -m logo >/dev/null 2>&1 || echo "wtype said no"
  n=0
  while ! command grep -q "$chord_shows is up" "$run/harbor.log" 2>/dev/null; do
    n=$((n + 1))
    [ "$n" -gt 60 ] && { echo "the chord did not reach the window list"; break; }
    sleep 0.2
  done
  sleep 1
  grim "${out%.png}-chord.png" && echo "wrote ${out%.png}-chord.png"
  wtype -d 120 "$TYPES" -s 600 -M ctrl -k u -m ctrl -s 600 "$TYPES" \
    >/dev/null 2>&1 || echo "wtype said no"
  sleep 2
  n=0
  while :; do
    query=$(env $env PORT="${PORT:-4005}" IN=HARBOR/USER FORM='(read-query)' \
             sbcl --no-userinit --non-interactive --load bench/talk.lisp \
             2>/dev/null | tail -1 || true)
    [ "$query" = "\"$TYPES\"" ] && break
    n=$((n + 1))
    [ "$n" -gt 8 ] && break
    sleep 1
  done
  grim "${out%.png}-typed.png" && echo "wrote ${out%.png}-typed.png"
  case "$query" in
    "\"$TYPES\"") echo "typed: $query, and that is what was sent" ;;
    "") echo "typed: nothing to ask; no port open" ;;
    *) echo "typed: it read $query, and $TYPES was sent" ;;
  esac
fi

echo "--- harbor"
[ -n "${HARBOR_KEEP_LOG:-}" ] && cp "$run/harbor.log" "$HARBOR_KEEP_LOG" && cp "$run/wm.log" "${HARBOR_KEEP_LOG%.log}-wm.log"
command grep -a -v '^;' "$run/harbor.log" | command grep -a -vE '^( |$)' | tail -20
