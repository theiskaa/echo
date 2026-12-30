#!/bin/bash
# usage: panel.sh [up | check]     (check when neither is named)
#   env: ECHO_BIN (the binary; default ../target/release/echo-linux), WORK (default a new folder),
#        PLUGIN (the bar plugin's folder; default ../omarchy/plugin), OMARCHY_PATH (default /usr/share/omarchy),
#        SCALE (the desktop's scale, for pictures as a screen at that scale shows them; default 1)
#
# Puts the bar plugin on a strip of bar in a desktop of its own, against a host of its own, and looks at it.
#   check  goes through what the panel shows, a picture of each in $WORK/shots, and says PASS or FAIL for each
#          thing checked
#   up     only starts it all and waits, to be looked at by hand:
#            quickshell ipc -p $WORK/config call bed toggle | say | act <what> | move <dy> | set <property> <json>
#            WAYLAND_DISPLAY=<the one printed> grim picture.png
#          The computers the panel lists are the lines of $WORK/macs.json while there is one, each line a list as
#          `echo-linux list --json` prints it; what the panel opens Echo's window with is in $WORK/launched.txt.
#
# Nothing here touches the session of the person at this computer or the bar they use: the strip of bar is a shell
# of its own (Omarchy's parts with another shell.qml) in a headless sway, where the pointer and the keys it is
# given land. Its host listens on UDP 17679 with a data folder and a panel socket of its own, the plugin looks for
# computers under a service name of its own, and Echo's window is never opened: what would open it is written down.
# Every process it starts is stopped by pid.
#
# The person's yes is given here by the script, by pressing the panel's own Allow, and only to the scratch viewers
# it started itself. A real device is always answered by the person at the computer.

here=$(cd "$(dirname "$0")" && pwd)
B=${ECHO_BIN:-$here/../target/release/echo-linux}
P=$(realpath "${PLUGIN:-$here/../omarchy/plugin}")
O=${OMARCHY_PATH:-/usr/share/omarchy}
W=${WORK:-$(mktemp -d)}
PORT=17679
E="$B host --port $PORT"
NAME="Panel host"
what=${1:-check}

[ -x "$B" ] || { echo "no binary at $B: run cargo build --release in linux/ first"; exit 2; }
for tool in sway foot wtype quickshell jq grim magick zbarimg; do
  command -v $tool > /dev/null || { echo "$tool is needed"; exit 2; }
done
mkdir -p "$W"/{host,home,a,b,viewer,config,log,shots}
echo "work folder: $W"

# What the plugin runs for Echo: the real one, as a viewer of its own that looks for computers under a service of
# its own, so nothing on the network here is asked anything. Its list is what macs.json says while there is one.
cat > "$W/echo-bed" << EOF
#!/bin/sh
if [ "\$1" = list ] && [ -f "$W/macs.json" ]; then
  while read -r line; do echo "\$line"; sleep 0.3; done < "$W/macs.json"
  exit 0
fi
exec env XDG_DATA_HOME="$W/viewer" ECHO_FIND_SERVICE=_echo-bed._udp ECHO_DIAL_PORT=$PORT "$B" "\$@"
EOF
# What the plugin runs to open Echo's window: here it only writes down what it was run with.
cat > "$W/launcher" << EOF
#!/bin/sh
echo "\$*" >> "$W/launched.txt"
EOF
chmod +x "$W/echo-bed" "$W/launcher"
: > "$W/launched.txt"

pids=()
stop_all() { for pid in "${pids[@]}"; do kill "$pid" 2> /dev/null; done; }
trap stop_all EXIT
failed=0
check() { # what, got, wanted
  if [ "$2" = "$3" ]; then echo "PASS $1: $2"; else echo "FAIL $1: $2 (wanted: $3)"; failed=1; fi
}

# --- a desktop of its own ---------------------------------------------------------------------------------------
cat > "$W/sway.config" << EOF
output HEADLESS-1 resolution 1920x1080 position 0,0 scale ${SCALE:-1}
xwayland disable
default_border none
exec sh -c 'echo "\$WAYLAND_DISPLAY \$SWAYSOCK" > $W/display'
EOF
env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 \
  sway -c "$W/sway.config" > "$W/log/sway.log" 2>&1 &
pids+=($!)
for _ in $(seq 1 50); do [ -s "$W/display" ] && break; sleep 0.1; done
read -r display sock < "$W/display" || { echo "the headless sway didn't start"; cat "$W/log/sway.log"; exit 2; }
desk="WAYLAND_DISPLAY=$display SWAYSOCK=$sock"

# --- a strip of bar with the plugin on it ---------------------------------------------------------------------------
for item in "$O"/shell/*; do
  [ "$(basename "$item")" = shell.qml ] || ln -sfn "$item" "$W/config/$(basename "$item")"
done
cat > "$W/config/shell.qml" << EOF
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// What the bar gives a plugin's widget: the surface it sits on, a PluginBarApi for \`bar\`, and its settings a
// moment after it is made.
ShellRoot {
  id: shell
  property var widget: null
  property var popout: null
  property var targets: []

  PluginBarApi {
    id: api
    pluginId: "insanearts.echo"
    moduleName: "insanearts.echo"
    foreground: Commons.Color.foreground
    barForeground: Commons.Color.foreground
    background: Commons.Color.background
    urgent: Commons.Color.urgent
    fontFamily: Style.font.family
    position: "top"
    barSize: Style.bar.sizeHorizontal
    activePopout: shell.popout
    clickTargets: shell.targets
    _registerClickTarget: function(target) {
      if (shell.targets.indexOf(target) < 0) shell.targets = shell.targets.concat([target])
    }
    _unregisterClickTarget: function(target) {
      shell.targets = shell.targets.filter(function(item) { return item !== target })
    }
    _requestPopout: function(owner) { shell.popout = owner }
    _releasePopout: function(owner) { if (shell.popout === owner) shell.popout = null }
    _targetBelongsToWindow: function(target, window) {
      return !!target && !!window && !!target.QsWindow && target.QsWindow.window === window
    }
  }

  PanelWindow {
    id: strip
    anchors { top: true; left: true; right: true }
    implicitHeight: Style.bar.sizeHorizontal
    color: Commons.Color.background
    Item { id: host; anchors.fill: parent; anchors.rightMargin: 24 }
  }

  // Loaded as the shell loads a plugin's widget: by its place alone and in the background, which is where a part
  // the plugin's qmldir leaves out isn't found.
  function made(component) {
    if (component.status === Component.Loading) return
    if (component.status !== Component.Ready) {
      console.log("BED_ERROR " + component.errorString())
      return
    }
    shell.widget = component.createObject(host, { height: Style.bar.sizeHorizontal })
    if (!shell.widget) {
      console.log("BED_ERROR " + component.errorString())
      return
    }
    shell.widget.anchors.right = host.right
    shell.widget.anchors.verticalCenter = host.verticalCenter
    Qt.callLater(function() {
      shell.widget.bar = api
      shell.widget.settings = { command: "$W/echo-bed", port: $PORT, launcher: "$W/launcher" }
      console.log("BED_READY")
    })
  }
  Component.onCompleted: {
    var component = Qt.createComponent("$P/Panel.qml", Component.Asynchronous)
    if (component.status === Component.Loading) component.statusChanged.connect(function() { shell.made(component) })
    else shell.made(component)
  }

  // Where the open panel's card is on the screen: Omarchy's panel says where it puts it.
  function box(w) {
    for (var i = 0; i < w.data.length; i++) {
      var part = w.data[i]
      if (part && part.cardTarget !== undefined) {
        var card = part.cardTarget
        return [Math.round(card.x), Math.round(card.y), Math.round(card.width), Math.round(card.height)]
      }
    }
    return [0, 0, 0, 0]
  }

  IpcHandler {
    target: "bed"
    function toggle(): void { shell.widget.toggle() }
    function act(what: string): void { shell.widget.act(what) }
    function move(dy: int): void { shell.widget.move(dy) }
    function set(name: string, value: string): void { shell.widget[name] = JSON.parse(value) }
    function say(): string {
      var w = shell.widget
      var middle = w.mapToItem(null, w.width / 2, w.height / 2)
      return JSON.stringify({ opened: w.opened, view: w.view, rows: w.rows, cursor: w.cursor, current: w.current,
        card: w.cardSays, armed: w.armed, adding: w.adding, problem: w.problem, startProblem: w.startProblem,
        summary: w.summary, look: w.look, shared: w.st !== null, turning: w.turning,
        macs: w.macs.map(function(mac) { return mac.name }), more: w.more, looking: w.looking, looked: w.looked,
        none: w.none,
        banner: w.announces, at: [Math.round(middle.x), Math.round(middle.y)], box: shell.box(w) })
    }
  }
}
EOF
# shellcheck disable=SC2086
env -u HYPRLAND_INSTANCE_SIGNATURE $desk OMARCHY_PATH="$O" QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE= \
  ECHO_SETTINGS="$W/settings.json" \
  quickshell -p "$W/config" --no-color > "$W/log/shell.log" 2>&1 < /dev/null &
shellpid=$!
pids+=($shellpid)
for _ in $(seq 1 100); do grep -qE 'BED_READY|BED_ERROR' "$W/log/shell.log" && break; sleep 0.1; done
grep -q BED_READY "$W/log/shell.log" || { echo "the strip of bar didn't come up"; cat "$W/log/shell.log"; exit 1; }

bed() { quickshell ipc --pid $shellpid call bed "$@"; }
say() { bed say | jq -c "$1"; }
# Waits until a filter over what the panel says gives what is wanted, and prints what it gave last.
until_say() { # filter, wanted
  local got
  for _ in $(seq 1 80); do got=$(say "$1"); [ "$got" = "$2" ] && break; sleep 0.1; done
  echo "$got"
}
shot() { sleep 0.4; env $desk grim "$W/shots/$1.png"; }
# A picture of the plugin's icon alone, with a little of the bar round it.
icon_shot() { sleep 0.4; env $desk grim -g "$(say '"\(.at[0] - 40),0 80x\(.at[1] * 2)"' | tr -d '"')" "$W/shots/$1.png"; }
# Pictures the icon until some of it is in a colour, and says 1 once it is.
until_colour() { # the picture's name, the colour
  local got=0
  for _ in $(seq 1 15); do
    icon_shot "$1"
    got=$(magick "$W/shots/$1.png" -alpha off -fuzz 6% -fill black +opaque "$2" -fill white -opaque "$2" \
      -format '%[fx:mean>0.02?1:0]' info:)
    [ "$got" = 1 ] && break
  done
  echo "$got"
}
# The keys and the pointer below are given while a scratch viewer is connected: its host then holds a keyboard and
# a pointer in this desktop, and without those sway hands neither to anything.
until_seat() { # the seat's capabilities wanted: 1 a pointer, 2 a keyboard
  local got
  for _ in $(seq 1 50); do
    got=$(env $desk swaymsg -t get_seats | jq '.[0].capabilities')
    [ "$got" = "$1" ] && break
    sleep 0.1
  done
  sleep 0.5
  echo "$got"
}
key() { env $desk wtype -k "$1"; sleep 0.2; }
point() { # x, y
  env $desk swaymsg -q seat seat0 cursor set "$1" "$2"
  sleep 0.3
}
click() { # x, y
  env $desk swaymsg -q seat seat0 cursor set "$1" "$2"
  env $desk swaymsg -q seat seat0 cursor press button1
  env $desk swaymsg -q seat seat0 cursor release button1
  sleep 0.3
}
# A click on the plugin's icon in the bar.
click_icon() { click $(say '.at | join(" ")' | tr -d '"'); }
# A place on the open panel's card, so far from its left and its top, or from its bottom where that is under 0.
on_card() { # dx, dy
  say "[.box[0] + $1, (if $2 < 0 then .box[1] + .box[3] else .box[1] end) + $2] | join(\" \")" | tr -d '"'
}
# A click on the open panel's card, where nothing is to be pressed: on its title, and on the title over a code.
click_card() { click $(on_card 40 24); }
click_code() { click $(on_card 170 92); }
# A row of the panel's menu, counted from the last: each is 28 high, and the last is 6 from the card's edge.
menu_row() { on_card 60 $((-20 - 28 * $1)); }
# The Stop of the banner in the corner of the screen: the banner is 12 under the bar and 12 from the edge, 60 high.
banner_stop() { say "[$((1920 / ${SCALE:-1} - 47)), .at[1] * 2 + 42] | join(\" \")" | tr -d '"'; }
# A click on the question over the screen, where nothing is to be pressed: on its picture of the device.
click_question() { click $((960 / ${SCALE:-1})) 100; }
# What Echo's window was last asked to open with.
launched() { tail -n 1 "$W/launched.txt"; }
# What the plugin's own file said that Qt took for a mistake.
warnings() { grep -E 'WARN|ERROR' "$W/log/shell.log" | grep -cF "$P"; }

# --- the host and what is asked of it -----------------------------------------------------------------------------
host_up() {
  env $desk HOME="$W/home" XDG_CONFIG_HOME="$W/home/.config" XDG_DATA_HOME="$W/host" \
    "$B" share --name "$NAME" --port $PORT \
    < /dev/null > "$W/log/host.log" 2>&1 &
  hostpid=$!
  pids+=($hostpid)
  for _ in $(seq 1 50); do $E state --json > /dev/null 2>&1 && return; sleep 0.1; done
  echo "the host didn't come up"; cat "$W/log/host.log"; exit 1
}
state() { $E state --json | jq -c "$1"; }
until_state() { # filter, wanted
  local got
  for _ in $(seq 1 80); do got=$(state "$1"); [ "$got" = "$2" ] && break; sleep 0.1; done
  echo "$got"
}
viewer_env() { echo "XDG_DATA_HOME=$W/$1 ECHO_VIEWER_NAME=Viewer-$1 ECHO_DIAL_PORT=$PORT"; }

# --- the computers the panel is told of -----------------------------------------------------------------------------
computer() { # name, key, whether it shares, whether it answers with another key
  jq -cn --arg name "$1" --arg key "$2" --argjson sharing "$3" --argjson other "${4:-false}" \
    '{name: $name, address: ($key + ".ts.net"), dial: "100.1.1.1", route: "tailnet", key: $key, paired: true,
      sharing: $sharing, otherKey: $other, opened: null}'
}
# Two: one that shares and one that is away, first as they stand before either has answered.
two() {
  jq -cn --argjson a "$(computer Studio aa02 null)" --argjson b "$(computer "Old MacBook Air" aa03 null)" '[$a, $b]'
  jq -cn --argjson a "$(computer Studio aa02 true)" --argjson b "$(computer "Old MacBook Air" aa03 false)" '[$a, $b]'
}
many() {
  {
    computer Office aa01 true; computer Studio aa02 true; computer "Old MacBook Air" aa03 false
    computer "Design iMac" aa04 true; computer "Lab Mac mini" aa05 true true; computer Kitchen aa06 true
    computer Attic aa07 false; computer Garage aa08 true
  } | jq -cs .
}
# What the panel finds from its next look on: a look under way is let end first, since it says what was there.
found() { # two or many
  until_say .looking false > /dev/null
  $1 > "$W/macs.json"
}

if [ "$what" = up ]; then
  host_up
  echo "the strip of bar is up: WAYLAND_DISPLAY=$display, quickshell pid $shellpid, host pid $hostpid"
  echo "  quickshell ipc --pid $shellpid call bed toggle"
  echo "stop it with Ctrl+C"
  wait $shellpid
  exit 0
fi
[ "$what" = check ] || { echo "no such thing to do: $what"; exit 2; }

# A window the keys land in while no panel takes them.
env $desk foot --app-id panel-sink sh -c "stty -echo; exec cat > $W/sink.txt" > "$W/log/foot.log" 2>&1 &
pids+=($!)
sleep 0.7

# --- what the panel shows, one thing after another ------------------------------------------------------------------
echo "== nothing shared"
check "with no host, the icon says so" "$(until_say '[.shared, .summary]' '[false,"Not sharing"]')" '[false,"Not sharing"]'
check "its mark is the ring behind the disc" "$(say .look)" '"idle"'
icon_shot icon-idle
bed toggle
check "opened, it is Echo's panel, and with no computer paired it says how to pair one" \
  "$(until_say '[.opened, .view, .none, .rows]' '[true,"main",true,["pairing","window","settings","quit"]]')" \
  '[true,"main",true,["pairing","window","settings","quit"]]'
shot off-empty
bed act pairing
check "its Pair… opens Echo's window to pair one, and the panel closes" "$(until_say .opened false) $(launched)" "false --pair"

echo "== the computers this one opens"
found two
bed toggle
check "they are listed as they are found" "$(until_say '[.looked, .macs]' '[true,["Studio","Old MacBook Air"]]')" \
  '[true,["Studio","Old MacBook Air"]]'
check "one that is away can't be chosen" "$(until_say .rows '["mac:aa02","window","settings","quit"]')" \
  '["mac:aa02","window","settings","quit"]'
bed move 1
check "the first row is the first computer" "$(say '[.cursor, .current]')" '[0,"mac:aa02"]'
shot off-macs
bed act mac:aa02
check "choosing it opens it in Echo's window" "$(until_say .opened false) $(launched)" "false --open aa02"
found many
bed toggle
check "five are shown, and the rest are said to be in Echo" "$(until_say '[(.macs | length), .more]' '[8,3]')" '[8,3]'
shot off-many
bed toggle
found two

echo "== sharing that doesn't start"
bed toggle
bed act on
why="only the copy on Echo's own port starts at login"
check "the panel says why" "$(until_say .startProblem "\"$why\"")" "\"$why\""
check "and the switch is let go" "$(say .turning)" false
shot callout
bed toggle

echo "== a code to scan"
host_up
check "it finds a host that starts" "$(until_say .shared true)" true
check "and what went wrong before is no longer said" "$(say .startProblem)" '""'
check "shared, the ring is filled in" "$(say .look)" '"shared"'
icon_shot icon-shared
check "closed, it asks for no code" "$(sleep 0.5; state .code)" null
bed toggle
check "opened with no device allowed, it shows a code" "$(until_say '[.view, .rows]' '["code",[]]')" '["code",[]]'
code=$(for _ in $(seq 1 50); do c=$(state '.code.text // empty' | jq -r .); [ -n "$c" ] && break; sleep 0.1; done; echo "$c")
shot code
# At twice the size: with dots as small as they are here, zbarimg reads about every other code.
magick "$W/shots/code.png" -scale 200% "$W/shots/code-large.png"
check "the code on screen reads as the code made" "$(zbarimg --raw -q "$W/shots/code-large.png")" "$code"

echo "== a device that scanned it"
env $(viewer_env a) timeout 80 "$B" scan "$code" --at 127.0.0.1 > "$W/log/scan-a.log" 2>&1 &
scanning=$!
check "it asks, on a card over the screen" "$(until_say .card '"asks"')" '"asks"'
check "Echo knows the asking is shown there" "$(state .card)" true
check "while a device asks, the mark is a ring again" "$(say .look)" '"shared, asking"'
bed act allow
sleep 0.3
check "an Allow in its first moment isn't taken" "$(state '.request != null')" true
icon_shot icon-asking
shot request-scanned
check "then it is armed" "$(until_say .armed true)" true
bed act allow
wait $scanning
check "allowed, the device is paired" "$(tail -1 "$W/log/scan-a.log")" "PAIRED with \"$NAME\""
check "and the card goes" "$(until_say .card '""')" '""'
check "and the panel is the panel again, with the way to pair another" \
  "$(until_say '[.view, .adding, .rows]' '["main",false,["mac:aa02","window","pair","settings","quit"]]')" \
  '["main",false,["mac:aa02","window","pair","settings","quit"]]'
check "the code is taken down" "$(until_state .code null)" null
shot shared
bed toggle

echo "== a device connected"
env $desk $(viewer_env a) timeout 60 "$B" watch 127.0.0.1 --seconds 40 > "$W/log/watch-a.log" 2>&1 &
watching=$!
check "the icon says who uses this computer" "$(until_say .summary '"In use by “Viewer-a”"')" '"In use by “Viewer-a”"'
check "and a banner in the corner says it came in" "$(until_say .banner true)" true
shot banner
check "an allowed device coming in opens nothing" "$(say .opened)" false
check "in use, the mark is on a capsule" "$(say .look)" '"in use"'
icon_shot icon-in-use
# The colour is kept in a file Echo's settings write: here one that wasn't there as the bar loaded.
printf '{ "statusColor": "purple" }\n' > "$W/settings.json.new" && mv "$W/settings.json.new" "$W/settings.json"
check "the capsule takes the status colour chosen in Echo's settings" "$(until_colour icon-status '#db34f2')" 1
check "its host holds a keyboard and a pointer here" "$(until_seat 3)" 3
check "the banner goes by itself" "$(until_say .banner false)" false
click_icon
check "a click on the icon opens the panel" \
  "$(until_say '[.opened, .view, .rows]' '[true,"main",["mac:aa02","window","pair","settings","quit"]]')" \
  '[true,"main",["mac:aa02","window","pair","settings","quit"]]'
shot session
# Sway hands an open panel the keys once it is clicked; Hyprland, which the panel is made for, as it opens.
click_card
check "a click on its title changes nothing" "$(say '[.opened, .shared, .summary]')" '[true,true,"In use by “Viewer-a”"]'
key Down; key Down; key Down; key Up
check "the arrows move over its rows" "$(say '[.cursor, .current]')" '[1,"window"]'
point $(menu_row 1)
check "and the pointer over a row chooses it" "$(until_say .current '"settings"')" '"settings"'
shot session-row
click $(menu_row 1)
check "a click on Settings… opens Echo's settings, and the panel closes" "$(until_say .opened false) $(launched)" "false --settings"
click_icon
until_say .opened true > /dev/null
click_card
key Up; key Up; key Up
check "from no row, Up goes to the last and on up" "$(say .current)" '"pair"'
key Return
check "Enter does the row under the cursor" "$(until_say '[.view, .adding]' '["code",true]')" '["code",true]'
check "a code isn't shown while a device is connected" "$(sleep 0.8; state '[.code, .pairing.problem]')" \
  '[null,"A device is connected. Stop its session to show a code."]'
shot code-refused
key Escape
check "Escape goes back to the panel" "$(until_say '[.opened, .view, .adding]' '[true,"main",false]')" '[true,"main",false]'
key Escape
check "and Escape again closes it" "$(until_say .opened false)" false
check "none of those keys went to the window behind" "$(cat "$W/sink.txt")" ""
click_icon
click_icon
check "a second click on the icon closes it" "$(until_say .opened false)" false

echo "== another device asks meanwhile"
env $desk $(viewer_env b) timeout 60 "$B" watch 127.0.0.1 --seconds 30 > "$W/log/watch-b.log" 2>&1 &
asking=$!
check "the card says who is in the way, and the panel stays shut" "$(until_say '[.opened, .card]' '[false,"blocked"]')" \
  '[false,"blocked"]'
check "the mark keeps its capsule while another device asks" "$(say .look)" '"in use, asking"'
shot request-blocked
click_question
env $desk wtype "typed meanwhile"
key Return
check "what is typed meanwhile goes where it was going, even after a click on the card" "$(cat "$W/sink.txt")" "typed meanwhile"
check "and answers nothing" "$(state '.request != null')" true
digits=$(grep 'VIEWER CODE' "$W/log/watch-b.log" | sed 's/.*: //' | tr -dc 0-9)
check "its digits are the viewer's" "$(state .request.code | tr -d '"')" "$digits"
bed act stop
check "its session stopped, Allow is offered" "$(until_say .card '"asks"')" '"asks"'
wait $watching
shot request-digits
until_say .armed true > /dev/null
bed act allow
check "allowed, the card goes" "$(until_say .card '""')" '""'
check "that device comes in, and the banner says so" "$(until_say '[.summary, .banner]' '["In use by “Viewer-b”",true]')" \
  '["In use by “Viewer-b”",true]'
until_seat 3 > /dev/null
click $(banner_stop)
check "the banner's Stop ends its session" "$(until_state .session null)" null
wait $asking
check "which that device had" "$(grep -c 'admitted by' "$W/log/watch-b.log")" 1
check "and the banner goes with it" "$(until_say .banner false)" false

echo "== the device in the way of a code"
# Its session was stopped, which keeps it out for 150 s: a host started again knows nothing of that.
kill $hostpid
wait $hostpid
host_up
env $desk $(viewer_env a) timeout 60 "$B" watch 127.0.0.1 --seconds 30 > "$W/log/watch-a2.log" 2>&1 &
watching=$!
until_say .summary '"In use by “Viewer-a”"' > /dev/null
until_seat 3 > /dev/null
printf '{ "statusColor": "green" }\n' > "$W/settings.json"
check "the capsule takes another colour as it is chosen" "$(until_colour icon-status-next '#30d158')" 1
bed toggle
bed act pair
check "asked for while a device is connected, the code says what is in the way" \
  "$(until_state .pairing.problem '"A device is connected. Stop its session to show a code."')" \
  '"A device is connected. Stop its session to show a code."'
# Sway takes the keys back from a panel a moment after it opens, so the click that gives them waits for that.
sleep 0.8
click_code
key Return
check "Enter there stops that device" "$(until_state .session null)" null
wait $watching
check "and the code shows without being asked for again" "$(until_state '.code != null' true) $(say .view)" 'true "code"'
shot code-after-stop
bed act done
bed toggle

echo "== the devices allowed"
check "both are kept" "$(until_say .summary '"Sharing"' > /dev/null; state '[.devices[].name] | sort')" '["Viewer-a","Viewer-b"]'

echo "== turned off from the panel"
bed toggle
bed act off
wait $hostpid
check "the host leaves" "$(tail -1 "$W/log/host.log")" "This computer is no longer shared."
check "and the panel says nothing is shared" "$(until_say '[.shared, .view, .turning]' '[false,"main",false]')" '[false,"main",false]'
shot off-after
bed act quit
check "Quit Echo closes Echo's window, and the panel" "$(until_say .opened false) $(launched)" "false --quit"

check "the plugin gave Qt nothing to warn about" "$(warnings)" 0
[ "$(warnings)" = 0 ] || grep -E 'WARN|ERROR' "$W/log/shell.log" | grep -F "$P" | sort -u | head -20
[ $failed = 0 ] && echo "ALL PASSED (pictures in $W/shots)" || echo "SOMETHING FAILED (logs in $W/log, pictures in $W/shots)"
exit $failed
