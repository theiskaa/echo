#!/bin/bash
# usage: lock.sh     (from a terminal in Hyprland)
#   env: ECHO_BIN (the binary; default ../target/release/echo-linux), WORK (default a new folder)
#
# Locks a computer and unlocks it from a scripted viewer, and says PASS or FAIL for each thing checked: a device that
# may, with the display on and off, with a password in a second layout and one no key types; one that may not; and a
# lock that opens while the password is being typed. What the device hears stops with each lock.
#
# Only Hyprland says that it is locked, so it runs in a Hyprland of its own, in a window on a workspace that never
# shows. The lock screen there is a stand-in with a made-up password (harness/lock). The desktop you are at is never
# locked, and no account's password is asked for: a wrong one counts against the account. What is heard is a private
# PipeWire's silence. Every process it starts is stopped by pid.

here=$(cd "$(dirname "$0")" && pwd)
B=${ECHO_BIN:-$here/../target/release/echo-linux}
W=${WORK:-$(mktemp -d)}
PORT=17681
E="$B host --port $PORT"

[ -x "$B" ] || { echo "no binary at $B: run cargo build --release in linux/ first"; exit 2; }
for tool in Hyprland hyprctl quickshell foot jq pipewire wireplumber wpctl; do
  command -v $tool > /dev/null || { echo "$tool is needed"; exit 2; }
done
[ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] || { echo "run it from a terminal in Hyprland"; exit 2; }
mkdir -p "$W"/{host,home,viewer,log}
echo "work folder: $W"

pids=() rooms=()
source "$here/pipewire.sh"
stop_all() { for pid in "${pids[@]}"; do kill "$pid" 2> /dev/null; done; wait 2> /dev/null; rooms_down; }
trap stop_all EXIT
failed=0
check() { # what, got, wanted
  if [ "$2" = "$3" ]; then echo "PASS $1: $2"; else echo "FAIL $1: $2 (wanted: $3)"; failed=1; fi
}

# --- a desktop of its own ---------------------------------------------------------------------------------------
# Its window's display is off, as a window out of sight is never drawn and a lock counts only once it is drawn on every
# display: what is tried runs on one without a screen.
cat > "$W/hyprland.lua" << EOF2
hl.config({
  ecosystem = { no_update_news = true, no_donation_nag = true },
  misc = { disable_hyprland_logo = true, key_press_enables_dpms = true },
  input = { kb_layout = "us,ge", repeat_rate = 40, repeat_delay = 250 },
})
hl.monitor({ output = "", mode = "1280x720", position = "auto", scale = 1 })
hl.monitor({ output = "WAYLAND-1", disabled = true })
hl.bind("SUPER + CTRL + L", hl.dsp.exec_cmd("quickshell ipc -p $here/lock call bed lock"))
EOF2
cat > "$W/nested" << EOF2
#!/bin/sh
export HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_SD_VARS=1
exec Hyprland -c "$W/hyprland.lua" > "$W/log/hyprland.log" 2>&1
EOF2
chmod +x "$W/nested"
known=$(hyprctl instances -j | jq -r '.[].instance')
hyprctl dispatch "hl.dsp.exec_cmd(\"$W/nested\", { workspace = \"special:echo-lock silent\" })" > /dev/null
for _ in $(seq 1 60); do
  read -r sig display nested <<< "$(hyprctl instances -j | jq -r '.[] | [.instance, .wl_socket, .pid] | @tsv' \
    | grep -vF "$known" | head -1)"
  [ -n "$nested" ] && break
  sleep 0.1
done
[ -n "$nested" ] || { echo "the Hyprland to lock didn't start"; tail -5 "$W/log/hyprland.log"; exit 2; }
pids+=("$nested")
desk="env -u DISPLAY HYPRLAND_INSTANCE_SIGNATURE=$sig WAYLAND_DISPLAY=$display"
for _ in $(seq 1 30); do $desk hyprctl output create headless ECHO-1 2> /dev/null | grep -q ok && break; sleep 0.1; done
$desk hyprctl reload > /dev/null

$desk foot --app-id behind sh -c "stty -echo -icanon; exec cat > $W/behind.txt" > "$W/log/foot.log" 2>&1 &
pids+=($!)
sound_up there
HOME="$W/home" XDG_CONFIG_HOME="$W/home/.config" XDG_DATA_HOME="$W/host" PIPEWIRE_RUNTIME_DIR="$room" $desk \
  "$B" share --name "Lock host" --port $PORT < /dev/null > "$W/log/host.log" 2>&1 &
pids+=($!)
for _ in $(seq 1 50); do $E state --json > /dev/null 2>&1 && break; sleep 0.1; done

viewer="env XDG_DATA_HOME=$W/viewer ECHO_VIEWER_NAME=Phone ECHO_VIEWER_KIND=iphone ECHO_DIAL_PORT=$PORT"
# It pairs first, and leaves: a yes to unlocking isn't taken while a device is connected.
$viewer timeout 20 "$B" watch 127.0.0.1 --seconds 1 > "$W/log/pair.log" 2>&1 &
pairing=$!
for _ in $(seq 1 80); do id=$($E state --json | jq -r '.request.id // empty'); [ -n "$id" ] && break; sleep 0.1; done
check "its digits are the viewer's" "$($E state --json | jq -r .request.code)" \
  "$(grep 'VIEWER CODE' "$W/log/pair.log" | sed 's/.*: //' | tr -dc 0-9)"
$E allow "$id"
wait $pairing
nobody() { # and for half a second more, as no yes is taken until then
  for _ in $(seq 1 50); do [ "$($E state --json | jq .session)" = null ] && break; sleep 0.1; done
  sleep 0.6
}
nobody
key=$($E state --json | jq -r '.devices[0].key')
check "it may not unlock until it is let" "$($E state --json | jq '.devices[0].unlock')" false
$E hear "$key" on

ipc() { $desk quickshell ipc -p "$here/lock" call bed "$1" > /dev/null 2>&1; }
# One lock screen, tried by the viewer: its name, on or off, the password, and what locks it, the viewer when nothing.
round() {
  local name=$1 may=$2 password=$3 lock=$4 locker
  nobody
  $E unlock "$key" "$may"
  : > "$W/behind.txt"
  LOCK_PASSWORD=$password LOCK_OPENS_AT=$opens $desk quickshell -p "$here/lock" > "$W/log/$name.lock.log" 2>&1 &
  locker=$!
  pids+=($locker)
  for _ in $(seq 1 50); do $desk quickshell ipc -p "$here/lock" show > /dev/null 2>&1 && break; sleep 0.1; done
  $viewer $desk timeout 40 "$B" stock 127.0.0.1 --desk hyprland --lock "$lock" "$password" \
    > "$W/log/$name.viewer.log" 2>&1
  ipc unlock
  sleep 0.2
  kill $locker; wait $locker 2> /dev/null
}
said() { grep -q "^PASS $2" "$W/log/$1.viewer.log" && echo yes || echo no; }
tried() { grep -o 'tried .*' "$W/log/$1.lock.log" | sed 's/^tried //' | tr '\n' '|'; }
keys() { grep -c 'qml.*: key$' "$W/log/$1.lock.log"; }

opens=0
round let on 'Aa1 ?x'
check "a device locks it with Super + Ctrl + L" "$(said let 'told that it is locked')" yes
check "what it hears stops then, and none is let until it opens" \
  "$(said let 'sound stops at the lock') $(said let 'and comes again')" "yes yes"
check "a device that may unlocks it" "$(said let 'the right one unlocks it')" yes
check "the lock screen got each password alone, and nothing else" "$(tried let)" 'not the password|Aa1 ?x|'
round dark on 'Aa1 ?x' "$desk quickshell ipc -p $here/lock call bed lock > /dev/null; sleep 1
  $desk hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })' > /dev/null"
check "with its display off" "$(said dark 'the right one unlocks it') $(tried dark)" 'yes not the password|Aa1 ?x|'
round georgian on 'ქა1A'
check "with a password in its second layout" \
  "$(said georgian 'the right one unlocks it') $(tried georgian)" 'yes not the password|ქა1A|'
round nokey on 'é1'
check "a password no key here types isn't begun" "$(tried nokey)" 'not the password|'
round notlet off 'Aa1 ?x'
check "a device that may not hears only of the lock" \
  "$(grep -o 'MayUnlock.*' "$W/log/notlet.viewer.log")" 'MayUnlock None'
check "and nothing of it is typed" "$(said notlet "a viewer that may not unlock it can't") $(keys notlet)" 'yes 0'
opens=3
round opened on 'Aa1 ?x'
check "opened meanwhile, no more of it goes, there or behind" "$(tried opened)$(tr -d '\0' < "$W/behind.txt")" x

check "no password is in the log" "$(grep -c 'not the password\|Aa1' "$W/log/host.log")" 0
if [ $failed = 0 ]; then echo "ALL PASSED"; else echo "SOMETHING FAILED (logs in $W/log)"; fi
exit $failed
