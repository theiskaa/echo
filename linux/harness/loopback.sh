#!/bin/bash
# usage: loopback.sh [pairing] [stock] [session] [bridge]     (all four when none is named)
#   env: ECHO_BIN (the binary; default ../target/release/echo-linux), WORK (default a new folder),
#        KIND=iphone|ipad (what the stock viewer says it is), STOCK_ARGS (more for `stock`), HOST_LOG=debug,
#        PORT (where its host listens; default 17678), so that several can run beside each other
#
# Runs a sharing host and scripted viewers on loopback and says PASS or FAIL for each thing checked.
#
# Nothing here touches the session of the person at this computer. It starts a headless sway of its own, where the
# viewers' typing, pointer and clipboard land. Its host listens on a port of its own with a data folder and a panel
# socket of its own, so a host on Echo's port keeps running untouched, and a home of its own for the files it is sent.
# Every process it starts is stopped by pid.
#
# The person's yes is given here by the script, over the panel's socket, and only to the scratch viewers it started
# itself after their digits matched. A real device is always answered by the person at the computer.

here=$(cd "$(dirname "$0")" && pwd)
B=${ECHO_BIN:-$here/../target/release/echo-linux}
W=${WORK:-$(mktemp -d)}
PORT=${PORT:-17678}
E="$B host --port $PORT"
NAME="Loopback host"

[ -x "$B" ] || { echo "no binary at $B: run cargo build --release in linux/ first"; exit 2; }
for tool in sway foot jq; do
  command -v $tool > /dev/null || { echo "$tool is needed"; exit 2; }
done
parts=${*:-pairing stock session bridge}
mkdir -p "$W"/{host,home/.config,a,b,c,d,fired,log}
echo 'XDG_DOWNLOAD_DIR="$HOME/Saved"' > "$W/home/.config/user-dirs.dirs"
echo "work folder: $W"

pids=()
stop_all() { for pid in "${pids[@]}"; do kill "$pid" 2> /dev/null; done; }
trap stop_all EXIT
failed=0
check() { # what, got, wanted
  if [ "$2" = "$3" ]; then echo "PASS $1: $2"; else echo "FAIL $1: $2 (wanted: $3)"; failed=1; fi
}

# --- a desktop of its own ---------------------------------------------------------------------------------------
cat > "$W/sway.config" << EOF
output HEADLESS-1 resolution 1920x1080 position 0,0 scale 1
xwayland disable
default_border none
focus_follows_mouse yes
workspace_layout default
bindsym Mod4+Mod1+space exec touch $W/fired/apps
bindsym Mod4+Mod1+Shift+comma exec touch $W/fired/notifications
bindsym --whole-window Mod4+button4 exec touch $W/fired/desktop-right
bindsym --whole-window Mod4+button5 exec touch $W/fired/desktop-left
exec sh -c 'echo "\$WAYLAND_DISPLAY \$SWAYSOCK" > $W/display'
EOF
env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 \
  sway -c "$W/sway.config" > "$W/log/sway.log" 2>&1 &
pids+=($!)
for _ in $(seq 1 50); do [ -s "$W/display" ] && break; sleep 0.1; done
read -r display sock < "$W/display" || { echo "the headless sway didn't start"; cat "$W/log/sway.log"; exit 2; }
desk="WAYLAND_DISPLAY=$display SWAYSOCK=$sock"

# --- the host and what is asked of it -----------------------------------------------------------------------------
host_up() { # label
  env $desk HOME="$W/home" XDG_CONFIG_HOME="$W/home/.config" XDG_DATA_HOME="$W/host" \
    RUST_LOG="${HOST_LOG:-info}" "$B" share --name "$NAME" --port $PORT \
    < /dev/null > "$W/log/$1.host.log" 2>&1 &
  hostpid=$!
  pids+=($hostpid)
  for _ in $(seq 1 50); do $E state --json > /dev/null 2>&1 && return; sleep 0.1; done
  echo "the host didn't come up"; cat "$W/log/$1.host.log"; exit 1
}
host_down() { kill -TERM $hostpid 2> /dev/null; wait $hostpid 2> /dev/null; }
state() { $E state --json | jq -c "$1"; }
# Waits until what a filter gives is no longer `null` (or, with a second word, no longer that), and prints it.
until_state() {
  local got=null
  for _ in $(seq 1 100); do
    got=$(state "$1")
    [ "$got" != null ] && [ "$got" != "${2:-null}" ] && break
    sleep 0.1
  done
  echo "$got"
}
viewer_env() { echo "XDG_DATA_HOME=$W/$1 ECHO_VIEWER_NAME=Viewer-$1 ECHO_DIAL_PORT=$PORT"; }
scan() { # who, code, [--wrong]
  local who=$1; shift
  env $(viewer_env "$who") timeout 80 "$B" scan "$@" --at 127.0.0.1 2>&1 | tail -1
}

# --- pairing by the code this computer shows ------------------------------------------------------------------------
pairing() {
  echo "== pairing by a scanned code"
  rm -f "$W/host/echo/allowed.json"
  host_up pairing
  $E code > "$W/log/code.log" 2>&1 &
  local codepid=$!
  pids+=($codepid)
  local first second third r
  first=$(until_state .code.text | jq -r .)

  if command -v zbarimg > /dev/null && command -v python3 > /dev/null; then
    $E state --json | python3 -c '
import json, sys
rows = json.load(sys.stdin)["code"]["rows"]
quiet, scale = 4, 8
side = len(rows) + quiet * 2
print(f"P1\n{side * scale} {side * scale}")
for y in range(side):
    line = " ".join(
        "1" if quiet <= y < side - quiet and quiet <= x < side - quiet and rows[y - quiet][x - quiet] == "1" else "0"
        for x in range(side) for _ in range(scale))
    for _ in range(scale):
        print(line)' > "$W/code.pbm"
    check "the code drawn reads back as the code made" "$(zbarimg --raw -q "$W/code.pbm")" "$first"
  else
    echo "SKIP the code drawn reads back: zbarimg and python3 are needed"
  fi

  scan a "$first" > "$W/log/scan-a.log" &
  local scanning=$!
  r=$(until_state .request)
  check "a scanned code asks the person, with no digits to compare" "$(echo "$r" | jq -c '[.viewer, .kind, .code]')" '["Viewer-a","iphone",null]'
  check "no code shows while a device waits" "$(state .code)" null
  $E allow "$(echo "$r" | jq .id)"
  wait $scanning
  check "allowed, it is paired and welcomed" "$(cat "$W/log/scan-a.log")" "PAIRED with \"$NAME\""
  check "it is kept as allowed" "$(state '[.devices[] | [.name, .kind]]')" '[["Viewer-a","iphone"]]'
  check "the same code from another device" "$(scan b "$first")" USED
  check "an allowed device that scans is let in" "$(scan a "$first")" "KNOWN to \"$NAME\""

  second=$(until_state .code.text "\"$first\"" | jq -r .)
  scan b "$second" > "$W/log/scan-b.log" &
  scanning=$!
  r=$(until_state .request)
  $E deny "$(echo "$r" | jq .id)"
  wait $scanning
  check "refused, it is told so" "$(cat "$W/log/scan-b.log")" "REFUSED by \"$NAME\""

  third=$(until_state .code.text "\"$second\"" | jq -r .)
  kill $codepid; wait $codepid 2> /dev/null
  sleep 0.3
  check "closing the view ends its codes" "$(state '[.code, .pairing]')" '[null,null]'
  check "a code from a view that closed" "$(scan b "$third")" "RAN OUT"
  # Three tries this minute: a's pairing, b's refused one, b's code that ran out.
  check "a fourth try in a minute is refused unread" "$(scan c "$third" --wrong)" "REFUSED by \"$NAME\""

  host_down
  check "told to stop, the host says so and takes its socket away" \
    "$(tail -1 "$W/log/pairing.host.log"); $(ls "$XDG_RUNTIME_DIR/echo/host-$PORT.sock" 2> /dev/null)" \
    "This computer is no longer shared.; "
}

# --- what Echo's own viewers do, in their order ----------------------------------------------------------------------
stock() {
  echo "== the stock viewer's scenario, its digits answered over the panel's socket"
  host_up stock
  rm -f "$W"/fired/* "$W/sink.txt"
  env $desk foot --app-id echo-sink -o key-bindings.clipboard-paste=Mod4+v \
    sh -c "stty -echo; exec cat > $W/sink.txt" > "$W/log/foot-sink.log" 2>&1 &
  local sink=$!
  pids+=($sink)
  sleep 0.5
  env $desk foot --app-id echo-other sh -c "sleep 600" > "$W/log/foot-other.log" 2>&1 &
  local other=$!
  pids+=($other)
  # Files are dragged from and to a window of GTK's, where there is one.
  mkdir -p "$W/dragged/Folder" && echo hello > "$W/dragged/a file.txt" && echo there > "$W/dragged/Folder/b"
  local drags=
  if python3 -c 'import gi; gi.require_version("Gtk", "3.0")' 2> /dev/null; then
    drags="--drags $W/drags.txt"
    : > "$W/drags.txt"
    env $desk GDK_BACKEND=wayland python3 "$(dirname "$0")/drags.py" "$W/drags.txt" \
      "$W/dragged/a%20file.txt" "$W/dragged/Folder" > "$W/log/drags.log" 2>&1 &
    pids+=($!)
  fi
  sleep 0.7

  # shellcheck disable=SC2086
  env $desk $(viewer_env c) ${KIND:+ECHO_VIEWER_KIND=$KIND} timeout 100 "$B" stock 127.0.0.1 --desk sway \
    --sink "$W/sink.txt" --fired "$W/fired" --second-data "$W/d" \
    --saved "$W/home/Saved/Echo" $drags $STOCK_ARGS > "$W/log/stock.viewer.log" 2>&1 &
  local viewer=$! answered=0 r id shown
  while kill -0 $viewer 2> /dev/null; do
    r=$(state .request 2> /dev/null)
    id=$(echo "$r" | jq -r '.id // 0')
    # The viewer's digits for this request, once it printed them.
    shown=$(grep 'VIEWER CODE' "$W/log/stock.viewer.log" | sed -n "$((answered + 1))p" | sed 's/.*: //' | tr -dc 0-9)
    if [ "${id:-0}" -gt $answered ] && [ -n "$shown" ]; then
      if [ "$(echo "$r" | jq -r .code)" = "$shown" ]; then
        # No yes is taken for half a second after a device left, as one before this may have.
        echo "the digits match ($shown): allowed"; sleep 0.6; $E allow "$id"
      else
        echo "FAIL the digits differ: here $(echo "$r" | jq -r .code), the viewer $shown"; failed=1; $E deny "$id"
      fi
      answered=$id
    fi
    sleep 0.1
  done
  wait $viewer
  check "the stock viewer ran to its end" "$?" 0
  grep -E '^(PASS|FAIL|SKIP)' "$W/log/stock.viewer.log"
  grep -q '^FAIL' "$W/log/stock.viewer.log" && failed=1
  kill $sink $other 2> /dev/null
  host_down
}

# --- what holds while a device is connected ----------------------------------------------------------------------------
session() {
  echo "== while a device is connected"
  rm -f "$W/host/echo/allowed.json"
  host_up session
  local r id watching asking codepid

  # A first device pairs by its digits and stays.
  env $desk $(viewer_env a) timeout 60 "$B" watch 127.0.0.1 --seconds 30 > "$W/log/watch-a.log" 2>&1 &
  watching=$!
  r=$(until_state .request)
  check "its digits are the viewer's" "$(echo "$r" | jq -r .code)" \
    "$(grep 'VIEWER CODE' "$W/log/watch-a.log" | sed 's/.*: //' | tr -dc 0-9)"
  $E allow "$(echo "$r" | jq .id)"
  check "who is connected, and what it shows" "$(until_state .session.display > /dev/null; state '[.session.viewer, .session.kind, .session.display]')" \
    '["Viewer-a","mac","HEADLESS-1"]'
  check "the list says it is the one connected" "$(state '[.devices[] | [.name, .connected]]')" '[["Viewer-a",true]]'

  $E code > "$W/log/code-session.log" 2>&1 &
  codepid=$!
  pids+=($codepid)
  sleep 1.2
  check "no code is made while it is connected" "$(state '[.code, .pairing.problem]')" \
    '[null,"A device is connected. Stop its session to show a code."]'

  env $desk $(viewer_env b) timeout 60 "$B" watch 127.0.0.1 --seconds 2 > "$W/log/watch-b.log" 2>&1 &
  asking=$!
  r=$(until_state .request)
  id=$(echo "$r" | jq .id)
  check "the request says who is in the way" "$(echo "$r" | jq -r .blocked)" "Viewer-a"
  check "a yes isn't taken while a device is connected" "$($E allow "$id" 2>&1)" \
    'Error: "Viewer-a" is connected. Stop its session, then allow.'

  $E stop
  wait $watching
  check "stopped, the viewer was told its session ended" "$(grep -c 'Notice(Ended)' "$W/log/watch-a.log")" 1
  check "nobody is connected" "$(until_state '.session == null' false > /dev/null; state .session)" null
  sleep 0.6
  check "then the yes is taken, half a second later" "$($E allow "$id" 2>&1)" ""
  wait $asking
  check "and that device comes in" "$(grep -c 'admitted by' "$W/log/watch-b.log")" 1
  check "a code shows again once nobody is connected" "$(until_state '.code != null' false)" true

  $E forget "$(state '.devices[] | select(.name == "Viewer-b") | .key' | tr -d '"')"
  check "a forgotten device is no longer allowed" "$(state '[.devices[].name]')" '["Viewer-a"]'
  kill $codepid; wait $codepid 2> /dev/null

  $E off
  wait $hostpid
  check "turned off from the panel, the host leaves" \
    "$(tail -1 "$W/log/session.host.log"); $(ls "$XDG_RUNTIME_DIR/echo/host-$PORT.sock" 2> /dev/null)" \
    "This computer is no longer shared.; "
}

# --- what the bar's panel runs, a line each way ------------------------------------------------------------------------
bridge_state() { grep '^{"state"' "$1" | tail -1 | jq -c "$2"; } # what it said, a filter over the last state
until_bridge() { # what it said, a filter that turns true
  for _ in $(seq 1 60); do [ "$(bridge_state "$1" "$2" 2> /dev/null)" = true ] && break; sleep 0.1; done
  bridge_state "$1" "$2"
}
bridge() {
  echo "== the panel's bridge"
  rm -f "$W/host/echo/allowed.json" "$W/bridge.in"
  mkfifo "$W/bridge.in"
  local said=$W/log/bridge.said watching

  # What it is asked is written to fd 7, as the panel writes to it. Nothing started here keeps that open, or the
  # bridge would never see its input end.
  exec 7<> "$W/bridge.in"
  $E watch < "$W/bridge.in" > "$said" 2> "$W/log/bridge.log" 7>&- &
  watching=$!
  pids+=($watching)
  check "with nothing shared, it says so" "$(until_bridge "$said" '.state == null')" true
  echo "stop" >&7
  sleep 0.3
  check "and what is asked meanwhile is answered here" "$(tail -1 "$said")" \
    '{"reply":{"error":"Echo isn'"'"'t sharing this computer.","ok":false}}'

  host_up bridge 7>&-
  check "it finds a host that starts, and passes on what it says" "$(until_bridge "$said" '.state.name == "Loopback host"')" true
  echo "code show" >&7
  check "asked for a code, one shows" "$(until_bridge "$said" '.state.code.text != null')" true
  check "what it asked is answered" "$(grep -c '^{"reply":{"ok":true}}' "$said")" 1

  # A panel on another monitor that closes.
  (echo "code hide"; sleep 0.5) | $E watch > "$W/log/bridge-other.said" 2>&1
  check "another panel closing leaves this one's code" "$(state '.code != null')" true
  echo "code hide" >&7
  check "its own closing ends the code" "$(until_bridge "$said" '.state.code == null and .state.pairing == null')" true

  echo "code show" >&7
  until_bridge "$said" '.state.code.text != null' > /dev/null
  exec 7>&-
  wait $watching
  check "it ends when the panel does" "$?" 0
  sleep 0.3
  check "and its code ends with it" "$(state '[.code, .pairing]')" '[null,null]'

  exec 7<> "$W/bridge.in"
  $E watch < "$W/bridge.in" > "$said" 2>> "$W/log/bridge.log" 7>&- &
  watching=$!
  pids+=($watching)
  until_bridge "$said" '.state.name != null' > /dev/null
  echo "on" >&7
  sleep 0.3
  check "a copy run by hand isn't made to start at login" "$(tail -1 "$said")" \
    '{"reply":{"error":"only the copy on Echo'"'"'s own port starts at login","ok":false}}'
  echo "off" >&7
  wait $hostpid
  check "turned off through it, the host leaves" "$(tail -1 "$W/log/bridge.host.log")" "This computer is no longer shared."
  check "and it says nothing is shared" "$(until_bridge "$said" '.state == null')" true
  exec 7>&-
  wait $watching
}

for part in $parts; do
  case $part in
    pairing | stock | session | bridge) $part ;;
    *) echo "no such part: $part"; exit 2 ;;
  esac
done
[ $failed = 0 ] && echo "ALL PASSED" || echo "SOMETHING FAILED (logs in $W/log)"
exit $failed
