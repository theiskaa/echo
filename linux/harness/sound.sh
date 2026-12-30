#!/bin/bash
# usage: sound.sh [sent] [played]     (both when none is named)
#   env: ECHO_BIN (the binary; default ../target/release/echo-linux), WORK (default a new folder), PORT (default 17691),
#        HOST_LOG=debug
#
# Runs a sharing host, and a scripted viewer that listens to it on loopback (sent) or Echo's own window that does
# (played), and says PASS or FAIL for each thing checked.
#
# Nothing here is heard or recorded of the person at this computer: each side has a private PipeWire for its sound
# system, whose two speakers are silent and whose microphone is made up, and the desktop is a headless sway. Every
# process it starts is stopped by pid.

here=$(cd "$(dirname "$0")" && pwd)
B=${ECHO_BIN:-$here/../target/release/echo-linux}
W=${WORK:-$(mktemp -d)}
PORT=${PORT:-17691}
E="$B host --port $PORT"

[ -x "$B" ] || { echo "no binary at $B: run cargo build --release in linux/ first"; exit 2; }
for tool in sway grim jq pipewire wireplumber pw-cat pw-dump wpctl ffmpeg; do
  command -v $tool > /dev/null || { echo "$tool is needed"; exit 2; }
done
parts=${*:-sent played}
mkdir -p "$W"/{host,home,viewer,desk,log,bin}
echo "work folder: $W"

pids=() rooms=()
source "$here/pipewire.sh"
stop_all() { for pid in "${pids[@]}"; do kill "$pid" 2> /dev/null; done; rooms_down; }
trap stop_all EXIT
failed=0
check() { # what, got, wanted
  if [ "$2" = "$3" ]; then echo "PASS $1: $2"; else echo "FAIL $1: $2 (wanted: $3)"; failed=1; fi
}

# --- a desktop of its own, and the host -------------------------------------------------------------------------------
cat > "$W/sway.config" << CONF
output HEADLESS-1 resolution 1280x720 position 0,0 scale 1
xwayland disable
default_border none
exec sh -c 'echo "\$WAYLAND_DISPLAY \$SWAYSOCK" > $W/display'
CONF
env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 \
  sway -c "$W/sway.config" > "$W/log/sway.log" 2>&1 &
pids+=($!)
for _ in $(seq 50); do [ -s "$W/display" ] && break; sleep 0.1; done
read -r display sock < "$W/display" || { echo "the headless sway didn't start"; exit 2; }
sound_up there
there=$room

env WAYLAND_DISPLAY="$display" HOME="$W/home" XDG_CONFIG_HOME="$W/home/.config" XDG_DATA_HOME="$W/host" \
  PIPEWIRE_RUNTIME_DIR="$there" RUST_LOG="${HOST_LOG:-info}" "$B" share --name "Sound host" --port "$PORT" \
  < /dev/null > "$W/log/host.log" 2>&1 &
pids+=($!)
for _ in $(seq 50); do $E state --json > /dev/null 2>&1 && break; sleep 0.1; done
state() { $E state --json | jq -c "$1"; }
viewer="env XDG_DATA_HOME=$W/viewer ECHO_VIEWER_NAME=Listener ECHO_DIAL_PORT=$PORT"

# The tone: one wave of 440 Hz at a quarter of the loudest, for as long as it is asked for.
ffmpeg -v error -f lavfi -i "sine=frequency=440:sample_rate=48000:duration=4" -af "volume=2,pan=stereo|c0=c0|c1=c0" \
  -f f32le "$W/tone.f32" < /dev/null
cat > "$W/bin/play" << CONF
#!/bin/sh
exec env PIPEWIRE_RUNTIME_DIR=$there pw-cat -p --raw --format f32 --rate 48000 --channels 2 --latency 1024 \\
  --sample-count \$(awk "BEGIN { print int(\$1 * 48000) }") "$W/tone.f32"
CONF
chmod +x "$W/bin/play"

# --- what a viewer is sent --------------------------------------------------------------------------------------------
allow() { # the yes to the device that asks
  for _ in $(seq 100); do [ "$(state '.request != null')" = true ] && break; sleep 0.1; done
  $E allow "$(state .request.id)"
}
key_of() { state ".devices[] | select(.name == \"$1\") | .key" | tr -d '"'; }
nobody() { # and for half a second more, as no yes is taken until then
  for _ in $(seq 60); do [ "$(state .session)" = null ] && break; sleep 0.1; done
  sleep 0.6
}

sent() {
  echo "== what a viewer is sent"
  local pairing listening key
  $viewer timeout 60 "$B" watch 127.0.0.1 --seconds 1 > "$W/log/pair-listener.log" 2>&1 &
  pairing=$!
  allow
  wait $pairing
  nobody
  key=$(key_of Listener)
  $E hear "$key" on
  check "let, the list says so" "$(state '[.devices[0].hear, .devices[0].unlock]')" "[true,false]"
  $viewer timeout 60 "$B" stock 127.0.0.1 --sound "$W/bin/play" "$E mute" "$E hear $key off" \
    > "$W/log/listening.log" 2>&1 &
  listening=$!
  for _ in $(seq 100); do [ "$(state .session.hears)" = true ] && break; sleep 0.05; done
  check "while it hears, this computer says so" "$(state .session.hears)" true
  check "it is what the speakers get that is recorded, not the microphone" "$(linked "$there" Input)" speakers
  wait $listening
  grep -E '^(PASS|FAIL|SKIP)' "$W/log/listening.log" || { tail -5 "$W/log/listening.log"; failed=1; }
  grep -q '^FAIL' "$W/log/listening.log" && failed=1
  check "once it left, nothing is recorded" "$(linked "$there" Input)" ""
  nobody
}

# --- what Echo's window plays -----------------------------------------------------------------------------------------
window() { # opens it, and waits for its picture
  $desk RUST_LOG=info "$B" connect 127.0.0.1 --name Desk > "$W/log/desk.log" 2>&1 &
  window=$!
  pids+=($window)
  for _ in $(seq 100); do grep -q 'Stream started' "$W/log/desk.log" && break; sleep 0.1; done
  sleep 1
}
close() { # as a person does, so that the other computer hears that it left
  $desk swaymsg -q '[app_id="echo-linux"] kill'
  wait $window 2> /dev/null
  nobody
}
hears() {
  for _ in $(seq 60); do [ "$(state .session.hears)" = "$1" ] && break; sleep 0.05; done
  state .session.hears
}
# The speaker's button: its middle is 42 points from the window's right edge, and 86 from its top.
press() {
  local right
  right=$($desk swaymsg -t get_tree | jq '[.. | select(.app_id? == "echo-linux")][0].rect | .x + .width')
  $desk swaymsg -q "seat seat0 cursor set $((right - 42)) 86
    seat seat0 cursor press button1; seat seat0 cursor release button1"
}
# What this side's speakers get for so many seconds, while something plays.
heard() { # seconds, command
  local seconds=$1 recording; shift
  in_room "$here_room" timeout "$seconds" pw-cat -r --raw --format f32 --rate 48000 --channels 2 --latency 256 \
    -P '{ stream.capture.sink = true }' "$W/heard.f32" > /dev/null 2>&1 &
  recording=$!
  sleep 0.4
  "$@" > /dev/null 2>&1
  wait $recording
  "$B" tone "$W/heard.f32"
}

played() {
  echo "== what Echo's window plays"
  local here_pid=${#pids[@]} r pairing
  sound_up here
  here_room=$room
  desk="env WAYLAND_DISPLAY=$display SWAYSOCK=$sock XDG_DATA_HOME=$W/desk ECHO_DIAL_PORT=$PORT ECHO_HOST_PORT=1
    ECHO_FIND_SERVICE=_echo-sound._udp ECHO_SETTINGS=$W/settings.json ECHO_APP= PIPEWIRE_RUNTIME_DIR=$here_room"
  $desk timeout 60 "$B" connect 127.0.0.1 --name Desk --yes --pair-only > "$W/log/pair.log" 2>&1 &
  pairing=$!
  allow
  wait $pairing
  nobody
  # How it follows the other computer's clock: the right way round, and with no click where the speed changes.
  for speed in 1.001 0.999; do
    r=$(heard 3.8 in_room "$here_room" "$B" tone --play $speed)
    echo "NOTE played at $speed: $r"
    check "played a thousandth faster or slower, a tone is that much higher or lower, and never clicks" \
      "$(echo "$r" | jq -c "[(.high - ($speed - 1) * 1e6 | fabs) < 20, .step < 200]")" "[true,true]"
  done
  window
  press
  for _ in $(seq 40); do [ "$(state '.session.askedSound != null')" = true ] && break; sleep 0.1; done
  check "not let yet, it hears nothing and opens no speaker, and that it asked is said here" \
    "$(state '[.session.hears, .session.askedSound != null]') $(linked "$here_room" Output)" "[false,true] "
  $desk grim "$W/refused.png"
  close
  $E hear "$(key_of Desk)" on

  window
  check "let, it still opens silent" "$(state .session.hears) $(linked "$here_room" Output)" "false "
  press
  check "its button pressed, it hears" "$(hears true) $(linked "$here_room" Output)" "true speakers"
  $desk grim "$W/heard.png"
  r=$(heard 3.6 "$W/bin/play" 2)
  echo "NOTE what it played: $r"
  check "it plays the tone whole, at its loudness, and nothing else" \
    "$(echo "$r" | jq -c '[.seconds > 1.9 and .seconds < 2.1, (.level - 0.25 | fabs) < 0.02, .else < 5, .silent]')" \
    "[true,true,true,0]"
  r=$(in_room "$here_room" pw-dump | jq '.[] | select(.info.props["node.name"] == "headphones") | .id')
  in_room "$here_room" wpctl set-default "$r"
  for _ in $(seq 40); do [ "$(linked "$here_room" Output)" = headphones ] && break; sleep 0.1; done
  check "it follows the output picked here" "$(state .session.hears) $(linked "$here_room" Output)" "true headphones"
  press
  check "pressed again, it is silent and closes the speaker" \
    "$(hears false) $(sleep 0.3; linked "$here_room" Output)" "false "
  press
  hears true > /dev/null
  $E mute
  check "stopped by the person there, it closes the speaker too" \
    "$(hears false) $(sleep 0.3; linked "$here_room" Output)" "false "
  press
  check "and pressed anew, it hears" "$(hears true)" true
  kill "${pids[$here_pid]}"
  check "with its sound system gone, that computer isn't recorded for nobody" \
    "$(hears false) $(linked "$there" Input)" "false "
  close
}

for part in $parts; do
  case $part in
    sent | played) $part ;;
    *) echo "no such part: $part"; exit 2 ;;
  esac
done
if [ $failed = 0 ]; then echo "ALL PASSED"; else echo "SOMETHING FAILED (logs in $W/log)"; fi
exit $failed
