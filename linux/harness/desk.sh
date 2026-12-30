# shellcheck shell=bash
# For the test scripts, which source this: how each says what passed, stops what it started, and has a desktop of its
# own.

pids=() rooms=() failed=0
stop_all() { # and the folders of the sound systems `pipewire.sh` started
  for pid in "${pids[@]}"; do kill "$pid" 2> /dev/null; done
  wait "${pids[@]}" 2> /dev/null
  for room in "${rooms[@]}"; do rm -r "${room:?}"; done
}
trap stop_all EXIT
check() { # what, got, wanted
  if [ "$2" = "$3" ]; then echo "PASS $1: $2"; else echo "FAIL $1: $2 (wanted: $3)"; failed=1; fi
}
nobody() { # and for half a second more, as no yes is taken until then
  for _ in $(seq 60); do [ "$($E state --json | jq .session)" = null ] && break; sleep 0.1; done
  sleep 0.6
}

# A headless sway, with what is said to this beside its own few lines. Sets `display`, `sock` and `desk`.
sway_up() { # size, scale
  { cat << CONF; cat; } > "$W/sway.config"
output HEADLESS-1 resolution $1 position 0,0 scale $2
xwayland disable
default_border none
exec sh -c 'echo "\$WAYLAND_DISPLAY \$SWAYSOCK" > $W/display'
CONF
  env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 \
    sway -c "$W/sway.config" > "$W/log/sway.log" 2>&1 &
  pids+=($!)
  for _ in $(seq 50); do [ -s "$W/display" ] && break; sleep 0.1; done
  read -r display sock < "$W/display" || { echo "the headless sway didn't start"; cat "$W/log/sway.log"; exit 2; }
  desk="WAYLAND_DISPLAY=$display SWAYSOCK=$sock"
}
