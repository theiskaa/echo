#!/bin/bash
# Takes Echo out of this Omarchy: its place in the bar, its window among your apps, its service, and the program.
#
#   uninstall.sh [--forget]    with --forget, what Echo keeps in ~/.local/share/echo goes too: this computer's key,
#                              the devices allowed, the computers it was paired with, each to be paired again, and the
#                              files pasted here.
#                              What its settings keep, in ~/.config/echo-linux, goes with them.
set -euo pipefail

bin=$HOME/.local/bin/echo-linux
unit=$HOME/.config/systemd/user/echo-host.service
plugins=$HOME/.config/omarchy/plugins
lib=$HOME/.local/lib/echo-linux
launcher=$HOME/.local/bin/echo-app
data=${XDG_DATA_HOME:-$HOME/.local/share}
kept=${XDG_CONFIG_HOME:-$HOME/.config}/echo-linux
id=insanearts.echo
# What the plugin was called before it was Echo's own.
former=tgomareli.echo

forget=0
case "${1:-}" in
  "") ;;
  --forget) forget=1 ;;
  -h | --help) sed -n '2,7p' "$0" | cut -c3-; exit 0 ;;
  *) echo "uninstall: unknown option: $1" >&2; exit 1 ;;
esac

export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}

systemctl --user disable --now echo-host.service 2> /dev/null || true
rm -f "$unit"
systemctl --user daemon-reload

# Out of the bar first, so the shell doesn't keep a place for a plugin that is gone.
for each in $id $former; do
  [[ -d $plugins/$each ]] || continue
  omarchy-shell -q shell setPluginEnabled $each false
  rm -rf "${plugins:?}/$each"
done
omarchy-shell -q shell rescanPlugins

# Its window, closed first if it is open.
[[ -x $launcher ]] && "$launcher" --quit
rm -rf "$lib"
rm -f "$launcher" "$data/applications/echo-linux.desktop"
rm -f "$data"/icons/hicolor/{256x256,512x512}/apps/echo-linux.png
command -v update-desktop-database > /dev/null && update-desktop-database -q "$data/applications" || true
rm -f "$bin" "$bin.new"

if (( forget )); then
  rm -rf "$data/echo" "$kept"
  # The logins of Macs an earlier Echo kept in the keyring, which nothing reads now.
  command -v secret-tool > /dev/null && secret-tool clear service echo-linux || true
  echo "Echo is out, with its key, the devices it allowed, the computers it was paired with, the files pasted here, and its settings."
else
  echo "Echo is out. Its key, the devices allowed and the files pasted here are kept, in $data/echo, and its settings, in $kept."
fi
