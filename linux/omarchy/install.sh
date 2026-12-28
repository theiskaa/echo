#!/bin/bash
# Puts Echo on this Omarchy: the program, the service that shares this computer from login on, its place in the bar,
# and Echo among your apps, whose window opens another computer from here. Run again after a change to put the new
# copy in.
#
#   install.sh [--name NAME]    NAME is what a device calls this computer; without it, the hostname.
#   install.sh --app            only its window and its place in the bar: the program and its service stay as they are.
#   install.sh --bar            only its place in the bar.
#   install.sh --program        only the program, and nothing that runs is stopped: the copy sharing now and a computer
#                               open now keep the program they started with. The next computer opened has the new
#                               one, and the service has it once it is next started.
#
# With none of these it stops a copy of Echo that is sharing now, so a device connected at that moment is cut off.
# The devices allowed so far stay allowed, and the Macs paired stay paired: they are kept in ~/.local/share/echo,
# which this leaves alone.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
source=$here/..
bin=$HOME/.local/bin/echo-linux
unit=$HOME/.config/systemd/user/echo-host.service
plugin=$HOME/.config/omarchy/plugins/insanearts.echo
app=$HOME/.local/lib/echo-linux/app
launcher=$HOME/.local/bin/echo-app
previous=$HOME/.local/lib/echo-linux/previous/echo-linux
data=${XDG_DATA_HOME:-$HOME/.local/share}
entry=$data/applications/echo-linux.desktop
icons=$data/icons/hicolor
kept=${XDG_CONFIG_HOME:-$HOME/.config}/echo-linux/settings.json
id=insanearts.echo
# What the plugin was called before it was Echo's own: a copy still there would be a second icon in the bar.
former=tgomareli.echo
port=7678

fail() { echo "install: $*" >&2; exit 1; }

name=""
bar_only=0
app_only=0
program_only=0
while (( $# > 0 )); do
  case "$1" in
    --name) name="${2:-}"; [[ -n $name ]] || fail "--name needs a name"; shift 2 ;;
    --bar) bar_only=1; shift ;;
    --app) app_only=1; shift ;;
    --program) program_only=1; shift ;;
    -h | --help) sed -n '2,15p' "$0" | cut -c3-; exit 0 ;;
    *) fail "unknown option: $1" ;;
  esac
done
# The name goes into the service's command line, where these would mean something else.
[[ $name != *[\"\\%\$]* ]] || fail "a name can't hold \" \\ % or \$"

holder() { ss -H -ulpn "sport = :$port" | grep -o 'pid=[0-9]*' | head -1 | cut -d= -f2; }

stop_sharing() {
  echo "== stopping the copy sharing now"
  local pid
  systemctl --user stop echo-host.service 2> /dev/null || true
  if pid=$(holder) && [[ -n $pid ]]; then
    [[ $(cat /proc/$pid/comm) == echo-linux ]] || fail "UDP port $port is held by $(cat /proc/$pid/comm) (pid $pid), not by Echo"
    echo "a copy run by hand (pid $pid) is stopped; the service shares from here on"
    kill $pid
    for _ in $(seq 1 50); do [[ -z $(holder) ]] && break; sleep 0.1; done
    [[ -z $(holder) ]] || fail "pid $pid still holds UDP port $port"
  fi
}

put_program() {
  echo "== the program and its service"
  local line
  install -Dm755 "$source/target/release/echo-linux" "$bin"
  mkdir -p "$(dirname "$unit")"
  while IFS= read -r line; do
    [[ $line == ExecStart=* && -n $name ]] && line="$line --name \"$name\""
    printf '%s\n' "$line"
  done < "$here/echo-host.service" > "$unit"
  systemctl --user daemon-reload
  systemctl --user enable --now echo-host.service
  for _ in $(seq 1 50); do "$bin" host state > /dev/null 2>&1 && break; sleep 0.1; done
  "$bin" host state > /dev/null || { systemctl --user status echo-host.service --no-pager | tail -15; fail "Echo didn't start"; }
}

# Echo among the apps, under Echo's own icon. Its windows say they are `echo-linux`, which is how the entry is named.
# The window is a folder of QML the shell's own runtime shows, and `echo-app` is what opens it. A copy open now keeps
# the parts it started with until it is opened again.
put_among_apps() {
  echo "== Echo among your apps"
  local size
  mkdir -p "$app"
  find "$app" -mindepth 1 -maxdepth 1 -name '*.qml' -delete
  # The parts it has in common with the bar are links here, and files there.
  cp -L "$here"/app/*.qml "$app/"
  # Echo's number, which its settings say.
  sed -n 's/^version = "\(.*\)"$/\1/p' "$source/Cargo.toml" | head -1 > "$app/version"
  # What its settings keep. The bar reads it too, and is sure to see a change only to a file that was there to watch.
  if [[ ! -e $kept ]]; then
    mkdir -p "$(dirname "$kept")"
    printf '{"statusColor":"system"}\n' > "$kept"
  fi
  install -Dm755 "$here/echo-app" "$launcher"
  for size in 256 512; do
    install -Dm644 "$here/icons/$size.png" "$icons/${size}x${size}/apps/echo-linux.png"
  done
  mkdir -p "$(dirname "$entry")"
  cat > "$entry" <<ENTRY
[Desktop Entry]
Type=Application
Name=Echo
GenericName=Remote Desktop
Comment=Open a computer that shares its screen with Echo
Exec=$launcher
Icon=echo-linux
Terminal=false
Categories=Network;RemoteAccess;
Keywords=mac;screen;remote;share;control;
StartupWMClass=echo-linux
ENTRY
  command -v update-desktop-database > /dev/null && update-desktop-database -q "$(dirname "$entry")" || true
}

known() { omarchy-shell shell listPlugins | jq -e --arg id $id 'any(.[]; .id == $id)' > /dev/null; }

put_in_bar() {
  echo "== its place in the bar"
  local stamp placed
  # The shell keeps the QML it loaded for as long as it runs, by where the file is: a changed file in the same place
  # stays the old one until the shell restarts, whatever is reloaded. So each copy goes in a folder named after what
  # is in it, and the manifest says which folder: a new copy is a new place, and the shell takes it at once.
  stamp=$(cat "$here"/plugin/*.qml "$here/plugin/qmldir" | sha256sum | cut -c1-12)
  mkdir -p "$plugin/$stamp"
  install -m644 "$here"/plugin/*.qml "$here/plugin/qmldir" "$plugin/$stamp/"
  jq --arg entry "$stamp/Panel.qml" '.entryPoints.barWidget = $entry' "$here/plugin/manifest.json" > "$plugin/$stamp/manifest.json"
  mv "$plugin/$stamp/manifest.json" "$plugin/manifest.json"
  # The copies before this one.
  find "$plugin" -mindepth 1 -maxdepth 1 ! -name manifest.json ! -name "$stamp" -exec rm -rf {} +
  omarchy-plugin-validate "$plugin"
  omarchy-shell shell rescanPlugins
  for _ in $(seq 1 50); do known && break; sleep 0.1; done
  known || fail "the shell didn't find the plugin in $plugin"
  # Only where it isn't in the bar already: a place you moved it to is kept, and so is the former one's. With neither,
  # its manifest says where.
  placed=$(omarchy-shell shell putBarWidget $id "{\"before\":\"$former\"}")
  [[ $placed == ok ]] || fail "the bar didn't take it: $placed"
  if [[ -d ${plugin%/*}/$former ]]; then
    omarchy-shell -q shell setPluginEnabled $former false
    rm -rf "${plugin%/*}/$former"
    omarchy-shell shell rescanPlugins
  fi
}

if (( program_only )); then
  (( ! bar_only && ! app_only )) && [[ -z $name ]] || fail "--program goes alone"
  command -v cargo > /dev/null || fail "cargo is needed, and isn't installed"
  echo "== building"
  (cd "$source" && cargo build --release)
  echo "== the program"
  # The one it takes the place of is kept, to go back to.
  kept_old=0
  if [[ -x $bin ]] && ! cmp -s "$source/target/release/echo-linux" "$bin"; then
    install -Dm755 "$bin" "$previous"
    kept_old=1
  fi
  # A new file under the old name: what runs now keeps the one it started with.
  install -Dm755 "$source/target/release/echo-linux" "$bin"
  echo
  echo "The new program is in $bin. A computer open now and the copy sharing this one keep the old program:"
  echo "the next computer opened has the new one, and the service once it is restarted:"
  echo "  systemctl --user restart echo-host.service    (a device connected at that moment is cut off)"
  (( ! kept_old )) || echo "To go back to the program before this one:  install -m755 $previous $bin"
  exit 0
fi

export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
for needed in cargo jq ss systemctl quickshell omarchy-shell omarchy-plugin-validate; do
  command -v $needed > /dev/null || fail "$needed is needed, and isn't installed"
done
[[ $(omarchy-shell shell ping 2> /dev/null) ]] || fail "the Omarchy shell isn't answering; run this from the desktop"
# A Mac finds this computer by what Avahi announces for it; without it everything else still works.
command -v avahi-publish-service > /dev/null || echo "install: avahi isn't installed, so Echo on a Mac won't find this computer by itself" >&2

omarchy-plugin-validate "$here/plugin"
# The shell takes the plugin's parts from the list in its qmldir and from nowhere else: one left out isn't found.
for part in "$here"/plugin/*.qml; do
  part=$(basename "$part" .qml)
  grep -q -E "^(singleton )?$part $part\.qml\$" "$here/plugin/qmldir" || fail "plugin/qmldir doesn't name $part.qml"
done

if (( ! bar_only && ! app_only )); then
  echo "== building"
  (cd "$source" && cargo build --release)
  stop_sharing
  put_program
fi
(( bar_only && ! app_only )) || put_among_apps
put_in_bar

echo
"$bin" host state
cat <<DONE

Echo is in the bar, at the right. Click it for a code to scan with Echo on your iPhone or iPad; once a device is
allowed, the same click shows who is connected and which devices you allowed. Echo on a Mac lists this computer
by itself, under Nearby Macs. A device that asks to come in is asked about at the top of the screen.
Echo is among your apps too: its window lists the computers that share, pairs with one, and opens it, and its
settings say which devices open this computer.
To open the bar's panel with a key, bind one to:  omarchy-shell shell toggle $id ''
To take all of this out again:                    $here/uninstall.sh
DONE
