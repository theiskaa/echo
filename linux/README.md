# `echo-linux`: Echo's program for Linux

One program for both sides of [Echo](https://echotail.net/) on Linux, speaking the wire of unmodified Echo on a Mac,
an iPhone and an iPad (wire version 5):

- **the host**: shares this computer, so that Echo on an iPhone, an iPad or a Mac opens it (`echo-linux share`);
- **the viewer**: opens a Mac that shares, in a window with the Mac app's controls (`echo-linux connect`).

The viewer began as the crate of [#1](https://github.com/theiskaa/echo/pull/1); the host and the Mac app's window
round the picture were added to it.

**On Omarchy, people install and use this through the app in [`omarchy/`](omarchy), and the guide for that is
[`../docs/omarchy.md`](../docs/omarchy.md):** what it needs, installing, running, setting up, connecting each device.
This page is for working on the program itself.

## Needs

```sh
sudo pacman -S --needed ffmpeg opus libpipewire wl-clipboard wayland-protocols rust
```

- **Building**: Rust, a C compiler, `pkgconf`, FFmpeg's `libavcodec`, `libavutil` and `libswscale`, Opus, and PipeWire
  1.4 or later. With `wayland-protocols` there, the build takes in the shim that keeps the compositor's shortcuts off
  while a Mac is controlled; without it, Super shortcuts stay with the desktop.
- **Sharing**: an NVIDIA GPU with `hevc_nvenc` in FFmpeg, and a compositor with `wlr-screencopy` version 3,
  `zwlr_virtual_pointer_v1` and `zwp_virtual_keyboard_v1` (Hyprland and sway have them). Only Hyprland says when it is
  locked (`hyprland_lock_notifier_v1`); on another compositor Echo doesn't know, and goes on posting input and sending
  what is copied; nor can a device unlock it there. `wl-clipboard` carries copied text and pictures, and Avahi
  (`avahi-publish-service`) is what a Mac finds this computer by.
- **Files, on either side**: `zwlr_data_control_manager_v1` puts them on the clipboard here and tells of a copy made
  since. On the side that shares, `zwlr_layer_shell_v1` lets drops and drags go by a cover over the display.
- **Opening a Mac**: FFmpeg decodes in software and `wgpu` draws through Vulkan, or OpenGL where there is no Vulkan.
- **Reaching each other**: UDP port 7678, fixed. Tailscale on both for anywhere; without it, the same network with
  that port open.

## Install what you built

```sh
omarchy/install.sh --name "Studio"    # everything: the program, its service, the bar item, the window
omarchy/install.sh --program          # only this program, into ~/.local/bin/echo-linux; nothing is stopped
omarchy/install.sh --app              # only the window and the bar item
omarchy/install.sh --bar              # only the bar item
omarchy/uninstall.sh                  # takes Echo out; --forget also drops the key, the devices and the settings
```

`--program` keeps the program it replaced in `~/.local/lib/echo-linux/previous/`, to go back to. What runs keeps the old
one; `systemctl --user restart echo-host.service` shares with the new one, and cuts off a connected device.

## The download

People don't build Echo: `release/build.sh` makes what they install, `dist/Echo-<version>-omarchy.tar.gz`, on any
computer with Docker, a Mac included. The download has the program for x86_64 and for aarch64, everything in `omarchy/`
and the licences of what is built in, and `omarchy/install.sh` there puts the program in place instead of building it.
FFmpeg is linked in, with only the decoder and the encoder Echo uses, so an Omarchy update can't take it away.
PipeWire and Opus are the system's, which Omarchy has: later ones keep working with a program built before them. The
version is `Cargo.toml`'s, its own and not Echo for Mac's.

## Commands

```sh
# Sharing this computer
echo-linux share [--name NAME]      # shares it, in the foreground; the service runs this
echo-linux host state               # what is shared, who is connected, the devices allowed, where it is reached
echo-linux host code                # a code for an iPhone or iPad to scan, in the terminal, until Ctrl-C
echo-linux host allow 3             # lets in the device that is asking, by its number in host state (deny refuses it)
echo-linux host stop                # ends the device's session, and keeps it out for about 3 minutes
echo-linux host forget <key>        # forgets an allowed device, by its key as `state` lists it
echo-linux host hear <key> on       # lets one hear all that this computer plays (off ends that)
echo-linux host mute                # stops what the device hears, until it asks again
echo-linux host unlock <key> on     # lets one type this computer's password at its lock screen (off ends that)
echo-linux host on                  # shares from now on, at every login (off stops sharing)
echo-linux host watch               # JSON lines for each change, taking what a panel asks on stdin

# Opening a Mac
echo-linux list [--json]            # the Macs this computer can open: paired, on the tailnet, on this network
echo-linux connect <mac>            # opens one, pairing by a code the first time
echo-linux connect <mac> --no-grab --cmd-key alt    # shortcuts stay with the desktop; Alt is the Mac's Command
echo-linux connect <mac> --events   # says each step as a JSON line, for Echo's window
echo-linux rename <key> <name>      # calls a paired Mac by another name here
echo-linux forget <mac>             # forgets a paired Mac here
echo-linux identity                 # this computer's key hash and data folder
```

`<mac>` is a Tailscale short name, a DNS name or an address. The commands marked `(scratch)` in `--help` (`watch`,
`probe`, `scan`, `type`, `tone`, `stock`) are test tools.

Pairing is approved by the person at the computer that is shared: `host allow` with its number here, Allow on the
Mac. Nothing in the program allows a device by itself.

## The window of a Mac that is open

It has the Mac app's bar over the picture: the list of computers, the Mac's name and what you are doing there, its
displays, Watch and Control, Fit and 100%, the numbers of the link, full screen, and Disconnect.

- It opens in **Watch**. **Control** (the button, a tap of `Right Ctrl`, or `Ctrl + Alt + Shift + G`) sends keys and
  clicks to the Mac and holds the compositor's shortcuts off (`zwp_keyboard_shortcuts_inhibit_v1`), so `Super + C`,
  `Super + Space` or `Super + Tab` reach the Mac as Command shortcuts. The same tap gives the keyboard back.
  Clicks and scrolls go only over the picture, and none while another display is awaited.
- `Ctrl + Alt + Shift + K` swaps which key is the Mac's Command (Super or Alt).
- **Clipboard**: text copied here (`wl-paste`) goes to the Mac as control starts, and with Command + V if it was copied
  since, or while files pasted before it are still on their way. Files and pictures go with Command + V alone, on a
  stream of their own, and the Mac pastes them itself. What a password manager marks as a password, or is longer than
  Echo sends, stays here: the first Command + V after it pastes nothing, and the window says why; the next pastes what
  the Mac holds. As control stops, and as the window closes, it sends `LetGo` and what was copied on the Mac comes to
  this clipboard (`wl-copy`), unless something newer was copied here meanwhile.
- **Drops**: files dragged onto the picture go where they are let go (`wl_data_device`, on the window's own connection
  and read by its own loop, `drop.rs`). Another display isn't asked for until the other computer has answered.
- **Drags out**: with the button held and the pointer 8 points outside the picture, the window sends `DraggedOut`.
  What the other computer then offers goes on as a drag here, under the same press (`start_drag`, `carry.rs`). The files
  are fetched once a program asks for the list, which is written only when they are here: Nautilus was seen to wait
  20 s, and Qt gives up after 1 s.
- **The speaker** at the picture's upper right asks for what the Mac plays, and mutes it. A visit starts silent. Sound
  stops when the picture does, and only a press brings it back.
- **A link gone quiet** for a second lets go of the Mac and says "Reconnecting…"; control comes back with the first
  answer, and sound doesn't. After 30 s without one the visit ends.

## Sound

Sound goes as Opus in datagrams, in the profile the viewer asks for: 80 kb/s in stereo by default, and 96 kb/s in
packets of 10 ms where the round trip is under 2 ms.

- **What this computer plays** is what its default output gets, before its volume and mute, wherever that output moves:
  the stream is marked `stream.capture.sink`, so WirePlumber links it to an output or to nothing, never to a microphone.
  A device hears it once the person here says so (`host hear`, or its ⋯ menu in Echo's settings), and that yes isn't
  taken while a device is connected or for half a second after. A device that asks before is refused, and the bar's banner says how it is let.
  Nothing is recorded until a device that may hear it asks; it stops at a lock, at a no, at Stop Sound, when the
  picture fails, and once the device has been quiet for 5 s.
- **What a Mac plays** is put in order, waits 60 ms or as much more as the link and the speaker call for, up to 150 ms,
  and is played by PipeWire, whose resampler follows the Mac's clock by a thousandth at the most. A packet that never
  comes is filled in by Opus.

## Unlocking

Echo takes no input for a locked computer but its password, and nothing copied, no file and no sound crosses.

- **A locked Mac.** For a Mac that lets this computer unlock it (on the Mac: Echo Settings › Devices › this computer ›
  Unlock), the window asks for the Mac's password, sends it once over Echo's own connection and doesn't keep it. The Mac
  types it only at its own lock screen.
- **This computer.** A device may once the person here says so (`host unlock`, or its ⋯ menu in Echo's settings), and
  that yes is taken only when the one for sound is. Its password is typed on the virtual keyboard, each key only after
  Hyprland said once more that the computer is locked, so none lands on what is behind the lock screen. One with a
  character that no key of the layouts here types isn't begun.

## Files it keeps

- `~/.local/share/echo/identity.p8` (`0600`): this computer's P-256 key
- `~/.local/share/echo/allowed.json` (`0600`): the devices allowed to open this computer, and which may hear it or
  unlock it
- `~/.local/share/echo/paired.json` (`0600`): the Macs paired, by key hash, with their addresses
- `~/.local/share/echo/lock`: empty; held while `identity.p8` or `paired.json` is changed, so two copies of Echo never
  do it at once
- `Echo` in the person's Downloads folder (`XDG_DOWNLOAD_DIR` of `user-dirs.dirs`): files a device sent. What is still
  arriving is in a hidden `.arriving-` folder there (`0700`), kept 125 s for a device that lost its link to go on
  with, and cleared when sharing starts if a copy was stopped under it
- `~/.local/share/echo/pasted/` (each paste or drop in a folder of its own, `0700`): files a device pasted, or dropped
  on a program here, for 7 days, the newest and up to 10 GB of them, as the clipboard and that program hold only where
  they are; a picture only while it arrives. What was pasted leaves the clipboard as the service stops
- `$XDG_RUNTIME_DIR/echo/host.sock`: where `echo-linux host` and the bar's panel reach the copy that shares

## Build and test

```sh
cargo build --release
cargo test --release
harness/loopback.sh        # the host against scripted viewers that behave like Echo's own apps
harness/panel.sh check     # the bar's panel, view by view
harness/sound.sh           # sound both ways, a tone measured at the other end
harness/lock.sh            # locking and unlocking, at a stand-in lock screen; from a terminal in Hyprland
```

- **Wire**: `src/wire.rs` is Echo's wire at version 5, tested against Echo's own fixtures in
  `../Tests/EchoWireTests/Fixtures/v5/`.
- **Sharing**: `screen.rs` follows the displays and the lock, `showing.rs` decides which display a device is shown,
  `picture.rs` copies it (`wlr-screencopy`), `upright.rs` turns the picture of a rotated or mirrored one, `encode.rs`
  with `csrc/hevc_encode.c` encodes HEVC 4:4:4 through `hevc_nvenc`, `inject.rs` is the virtual pointer and keyboard,
  `drags.rs` posts a real drag of what a device dropped (`wl_data_device`, from a clear `wlr-layer-shell` surface over
  the display) and reads what a drag out of the picture holds, `share.rs` and `host.rs` are admission, the session and
  the devices allowed, `announce.rs` and `invite.rs` are how a Mac and an iPhone find this computer.
- **Files**: in `src/files/`, `arrivals.rs` answers each stream a device opens. `receive.rs` takes files in, through
  `intake.rs`, which checks what comes, and `store.rs`, which writes it. `walk.rs` looks through what was copied here,
  `send.rs` gives it at the rate of `pace.rs`, and goes on with it for 125 s after a device lost its link, and
  `offer.rs` is `echo-linux offer`, which holds pasted files on the clipboard. `transfers.rs` sends what is pasted into
  the computer that is open, `bring.rs` brings what was copied there, and `chrome/files.rs` is their card.
- **Viewing**: `session.rs` is a visit to another computer, and `session/control.rs` keeps its keys, pastes and let goes
  in order. `csrc/hevc_decode.c` decodes with low delay and slice threads, and `src/render.rs` draws the planes through
  `wgpu` with Echo's BT.709 video-range matrix. `chrome.rs` and `chrome/` are the Mac app's window.
- **Sound**, for both: `sound.rs` and `sound/`. `stream.rs` with `csrc/sound.c` is PipeWire, `opus.rs` is libopus,
  `sounding.rs` and `cut.rs` send what this computer plays, and `hearing.rs`, `queue.rs`, `jitter.rs` and `playout.rs`
  play another's.

The first three run in a headless sway of their own, with a scratch identity and a port of their own, so none touches
the desktop or the service that shares it; `sound.sh` has a private PipeWire for each side too, with silent speakers and
a made-up microphone, so nothing is heard or recorded here. Only Hyprland says that it is locked, so `lock.sh` opens one
of its own on a workspace that never shows, and locks that with a made-up password.

What the tests set, and nothing else needs: `ECHO_FIND_SERVICE` names another Bonjour service than Echo's to look
for, `ECHO_SETTINGS` another settings file, `ECHO_APP_DIR` another copy of the window's files for `echo-app`, and
`ECHO_START=settings` opens the settings alone. For the window of a computer that is open: `ECHO_HOST_PORT` is the
port of this computer's own sharing, which its list shows and switches (a test names a scratch host's, or the switch
reaches the real service); `ECHO_APP` is the launcher it hands over to when it runs without Echo's window (empty for
none); `ECHO_PRETEND` (`locked`, `unlock`, `lid`, `recording`, `failed`, `undecoded`, `silent`, `waiting`, `watch-only`,
`accessibility`, `displays`) makes it show what a Mac in that state would have it show.

`connect --events` says each step as a JSON line (`connecting`, `code`, `waiting`, `open`, `ended`, `failed`,
`stopped`), and `ask` for what the person asked for in that window and Echo's own window does: `{"event":"ask",
"what":"open","id":…}` as it leaves for another computer, `"what":"pair"`, and `"what":"settings"`. An `ended` that
the other computer caused says `"by":"there"`, with `"why":"other-account"` where another account came in front on
it, or `"why":"lost"` where the connection was lost.
