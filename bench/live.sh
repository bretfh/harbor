#!/bin/sh
set -u

here=${XDG_CACHE_HOME:-$HOME/.cache}/harbor/bench
run=$here/run
cd "$(dirname "$0")/.."
repo=$PWD

lisp_env() {
  export LD_LIBRARY_PATH="$GUIX_ENVIRONMENT/lib"
  export CL_SOURCE_REGISTRY="$repo//:$GUIX_ENVIRONMENT/share/common-lisp//"
  export ASDF_OUTPUT_TRANSLATIONS="/:$HOME/.cache/common-lisp/harbor/"
}

seat_env() {
  [ -f "$here/env" ] || { echo "no headless seat; run: bench/live.sh up"; exit 1; }
  . "$here/env"
  unset HARBOR_CONFIG
}

start_harbor() {
  lisp_env
  sbcl --dynamic-space-size 2048 --noinform --no-userinit \
    --eval '(require :asdf)' \
    --eval '(handler-bind ((warning (function muffle-warning))) (asdf:load-system :harbor/all))' \
    --eval '(progn (harbor/live:start-slynk :port 4977) (harbor:main))' \
    >>"$here/harbor.log" 2>&1 &
  echo $! > "$run/harbor.pid"
}

case "${1:-}" in
  up)
    rm -rf "$run"; mkdir -p "$run" "$here/state" "$here/config"; chmod 700 "$run"
    : > "$here/harbor.log"
    mkdir -p "$here/state/harbor"
    printf '(:LOCK-AFTER-MINUTES 0)\n' > "$here/state/harbor/settings.lisp"
    export XDG_RUNTIME_DIR="$run" WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1
    export WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
    export XDG_STATE_HOME="$here/state" XDG_CONFIG_HOME="$here/config"
    unset HARBOR_CONFIG WAYLAND_DISPLAY DISPLAY
    printf '#!/bin/sh\nexec sleep 36000\n' > "$run/init"; chmod +x "$run/init"
    river -c "$run/init" >"$here/river.log" 2>&1 &
    echo $! > "$run/river.pid"
    while ! ls "$run" | command grep -q '^wayland-[0-9]*$'; do sleep 0.1; done
    W=$(ls "$run" | command grep '^wayland-[0-9]*$' | head -1)
    echo "export XDG_RUNTIME_DIR=$run WAYLAND_DISPLAY=$W XDG_STATE_HOME=$here/state XDG_CONFIG_HOME=$here/config" > "$here/env"
    seat_env
    start_harbor
    n=0
    while ! command grep -q "desktop is up" "$here/harbor.log"; do
      n=$((n + 1)); [ "$n" -gt 600 ] && { tail -20 "$here/harbor.log"; exit 1; }
      sleep 0.2
    done
    echo "headless seat up on $W" ;;
  again)
    seat_env; start_harbor ;;
  down)
    for p in harbor river; do
      [ -f "$run/$p.pid" ] && kill "$(cat "$run/$p.pid")" 2>/dev/null
    done
    for e in /proc/[0-9]*/environ /proc/[0-9]*/cmdline; do
      tr '\0' '\n' 2>/dev/null <"$e" | command grep -q "$run" || continue
      p=${e#/proc/}; kill "${p%%/*}" 2>/dev/null
    done
    sleep 1
    for e in /proc/[0-9]*/environ /proc/[0-9]*/cmdline; do
      tr '\0' '\n' 2>/dev/null <"$e" | command grep -q "$run" || continue
      p=${e#/proc/}; kill "${p%%/*}" 2>/dev/null
    done
    rm -f "$here/env"; true ;;
  run)
    shift; seat_env; lisp_env; sh -c "$*" ;;
  talk)
    lisp_env
    PORT=4977 IN=HARBOR/USER \
      FORM="(handler-case (progn $2) (error (c) (let ((m (remove #\\Newline (format nil \"ERROR: ~a\" c)))) (subseq m 0 (min 300 (length m))))))" \
      sbcl --no-userinit --non-interactive --load bench/talk.lisp 2>&1 | sed -n '/^distribution/,$p' | tail -n +2 ;;
  point)
    seat_env; lisp_env
    STEPS="$2" sbcl --noinform --no-userinit --non-interactive --load bench/pointer.lisp 2>&1 \
      | command grep -v '^;' ;;
  shot)
    seat_env; grim "$here/${2:-shot}.png" && echo "$here/${2:-shot}.png" ;;
  log)
    command grep -av '^;' "$here/harbor.log" | command grep -avE '^( |$)' | tail -"${2:-20}" ;;
  *)
    echo "bench/live.sh up | again | down | run CMD | talk FORM | point STEPS | shot NAME | log [N]"
    exit 1 ;;
esac
