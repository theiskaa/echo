# shellcheck shell=bash
# For the test scripts, which source this: a sound system of their own, with two silent speakers and a made-up
# microphone. It is started with nothing of the one of the person at this computer.

# Sets `room`, the folder its socket is in, which must be a short path. Its wireplumber has the rules that link streams
# and none that open a real device. What it starts is in `pids`, and its files in `$W`.
sound_up() { # name
  room=$(mktemp -d "$XDG_RUNTIME_DIR/echo-sound.XXXXXX")
  rooms+=("$room")
  cat > "$W/$1.conf" << CONF
context.properties = { core.daemon = true core.name = pipewire-0 support.dbus = false }
context.spa-libs = {
  audio.convert.* = audioconvert/libspa-audioconvert
  audio.adapt = audioconvert/libspa-audioconvert
  support.* = support/libspa-support
  audiotestsrc = audiotestsrc/libspa-audiotestsrc
}
context.modules = [
  { name = libpipewire-module-protocol-native }
  { name = libpipewire-module-metadata }
  { name = libpipewire-module-spa-node-factory }
  { name = libpipewire-module-client-node }
  { name = libpipewire-module-access }
  { name = libpipewire-module-adapter }
  { name = libpipewire-module-link-factory }
  { name = libpipewire-module-session-manager }
]
context.objects = [
  { factory = metadata args = { metadata.name = default } }
  { factory = spa-node-factory
    args = { factory.name = support.node.driver node.name = clock node.group = pipewire.dummy
      priority.driver = 20000 } }
  { factory = adapter
    args = { factory.name = support.null-audio-sink node.name = speakers media.class = Audio/Sink
      audio.position = [ FL FR ] priority.session = 1000 } }
  { factory = adapter
    args = { factory.name = support.null-audio-sink node.name = headphones media.class = Audio/Sink
      audio.position = [ FL FR ] priority.session = 900 } }
  { factory = adapter
    args = { factory.name = audiotestsrc node.name = microphone media.class = Audio/Source audio.position = [ MONO ]
      priority.session = 2000 } }
]
CONF
  local alone="DBUS_SESSION_BUS_ADDRESS=unix:path=/nowhere DBUS_SYSTEM_BUS_ADDRESS=unix:path=/nowhere"
  local kept="XDG_RUNTIME_DIR=$room XDG_STATE_HOME=$W/$1-state XDG_CONFIG_HOME=$W/$1-config"
  env $alone $kept PIPEWIRE_RUNTIME_DIR="$room" pipewire -c "$W/$1.conf" > "$W/log/$1.pipewire.log" 2>&1 &
  pids+=($!)
  for _ in $(seq 50); do [ -S "$room/pipewire-0" ] && break; sleep 0.05; done
  env $alone $kept PIPEWIRE_RUNTIME_DIR="$room" wireplumber -p policy > "$W/log/$1.wireplumber.log" 2>&1 &
  pids+=($!)
  for _ in $(seq 50); do
    in_room "$room" wpctl inspect @DEFAULT_AUDIO_SINK@ > /dev/null 2>&1 && return
    sleep 0.1
  done
  echo "the private sound system didn't start"; tail -3 "$W/log/$1".*.log; exit 2
}
in_room() { # room, command: with that sound system for its own
  local room=$1; shift
  env PIPEWIRE_RUNTIME_DIR="$room" "$@"
}
# What a stream of Echo's is linked to, by the names of the nodes at the other ends.
linked() { # room, Input or Output
  in_room "$1" pw-dump | jq -r --arg way "$2" '
    (map(select(.type == "PipeWire:Interface:Node") | {(.id | tostring): .info.props}) | add) as $nodes
    | [.[] | select(.type == "PipeWire:Interface:Link")
      | [$nodes[.info["output-node-id"] | tostring], $nodes[.info["input-node-id"] | tostring]]
      | if $way == "Input" then reverse else . end
      | select(.[0]["application.name"] == "Echo" and .[0]["media.class"] == "Stream/\($way)/Audio")
      | .[1]["node.name"]]
    | unique | join(" ")'
}
rooms_down() { for room in "${rooms[@]}"; do rm -r "${room:?}"; done; }
