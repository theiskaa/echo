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
sudo pacman -S --needed ffmpeg wl-clipboard libsecret wayland-protocols rust
```

- **Building**: Rust, a C compiler, `pkgconf`, and FFmpeg's `libavcodec`, `libavutil` and `libswscale`. With
  `wayland-protocols` there, the build takes in the shim that keeps the compositor's shortcuts off while a Mac is
  controlled; without it, Super shortcuts stay with the desktop.
- **Sharing**: an NVIDIA GPU with `hevc_nvenc` in FFmpeg, and a compositor with `wlr-screencopy` version 3,
  `zwlr_virtual_pointer_v1` and `zwp_virtual_keyboard_v1` (Hyprland and sway have them). `wl-clipboard` carries copied
  text, and Avahi (`avahi-publish-service`) is what a Mac finds this computer by.
- **Opening a Mac**: FFmpeg decodes in software and `wgpu` draws through Vulkan. `libsecret` (`secret-tool`) is only
  for a saved unlock login, and `gum` only for `echo-linux launch --tui`.
- **Reaching each other**: UDP port 7678, fixed. Tailscale on both for anywhere; without it, the same network with
  that port open.

## Install

```sh
omarchy/install.sh --name "Studio"    # the program, its service, the bar item, the window
omarchy/install.sh --program          # only this program, into ~/.local/bin/echo-linux; nothing is stopped
```

## Commands

```sh
# Sharing this computer
echo-linux share [--name NAME]      # shares it, in the foreground; the service runs this
echo-linux host state               # what is shared, who is connected, the devices allowed, where it is reached
echo-linux host code                # a code for an iPhone or iPad to scan, in the terminal, until Ctrl-C
echo-linux host allow               # lets in the device that is asking (deny refuses it)
echo-linux host stop                # ends the session of the device using this computer
echo-linux host forget <key>        # forgets an allowed device, by its key as `state` lists it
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

# The launcher and the unlock of #1
echo-linux                          # its launcher window (the same as `echo-linux launch`; `--tui` for a terminal)
echo-linux unlock <mac>             # unlocks a locked Mac over Apple Screen Sharing, then opens it
echo-linux connect <mac> --unlock
echo-linux auth set <mac> [--user <macos-user>]     # keeps a Mac's login in the system keyring (clear drops it)
```

`<mac>` is a Tailscale short name, a DNS name or an address. The commands marked `(scratch)` in `--help` (`watch`,
`probe`, `scan`, `type`, `stock`) are test tools.

Pairing is approved by the person at the computer that is shared: `host allow` here, Allow on the Mac. Nothing in
the program allows a device by itself.

## The window of a Mac that is open

It has the Mac app's bar over the picture: the list of computers, the Mac's name and what you are doing there, its
displays, Watch and Control, Fit and 100%, the numbers of the link, full screen, and Disconnect.

- It opens in **Watch**. **Control** (the button, a tap of `Right Ctrl`, or `Ctrl + Alt + Shift + G`) sends keys and
  clicks to the Mac and holds the compositor's shortcuts off (`zwp_keyboard_shortcuts_inhibit_v1`), so `Super + C`,
  `Super + Space` or `Super + Tab` reach the Mac as Command shortcuts. The same tap gives the keyboard back.
- `Ctrl + Alt + Shift + K` swaps which key is the Mac's Command (Super or Alt), `C` in its place syncs the clipboard,
  and `U` unlocks with a saved login.
- **Clipboard**: Command + V sends this computer's clipboard text (`wl-paste`) with the key. As control stops, the
  window sends `LetGo` and what was copied on the Mac comes to this clipboard (`wl-copy`).
- **Files**: a file dropped on the window while controlling is sent to the Mac at that place (the code of #1; not
  tried on a real Mac since).

## Unlocking a locked Mac

Echo takes no input for a locked Mac. Two ways round that are in the program:

- **In the window.** For a Mac that lets this computer unlock it (on the Mac: Echo Settings › Devices › this
  computer › Unlock), the window asks for the Mac's password, types it there once and doesn't keep it.
- **Over Apple Screen Sharing**, the way of #1, not tried since. With Screen Sharing or Remote Management on
  in the Mac's System Settings and a login saved with `echo-linux auth set <mac>` (kept in the system keyring through
  `secret-tool`, never in a file), `echo-linux unlock <mac>` or `connect --unlock` signs in over port 5900, unlocks
  the screen and waits for Echo to say so. It keeps that connection open and idle while Echo is used, since macOS
  locks the Mac again when it closes.

## Files it keeps

- `~/.local/share/echo/identity.p8` (`0600`): this computer's P-256 key
- `~/.local/share/echo/allowed.json` (`0600`): the devices allowed to open this computer
- `~/.local/share/echo/paired.json` (`0600`): the Macs paired, by key hash, with their addresses
- `$XDG_RUNTIME_DIR/echo/host.sock`: where `echo-linux host` and the bar's panel reach the copy that shares
- `~/.local/state/echo/echo.log`: the launcher's log, with `--tui`
- the system keyring (`org.freedesktop.secrets`): a Mac's unlock login, if one was saved

## Build and test

```sh
cargo build --release
cargo test --release
harness/loopback.sh        # the host against scripted viewers that behave like Echo's own apps
harness/panel.sh check     # the bar's panel, view by view
```

- **Wire**: `src/wire.rs` is Echo's wire at version 5, tested against Echo's own fixtures in
  `../Tests/EchoWireTests/Fixtures/v5/`.
- **Sharing**: `picture.rs` copies the screen (`wlr-screencopy`), `encode.rs` with `csrc/hevc_encode.c` encodes HEVC
  4:4:4 through `hevc_nvenc`, `inject.rs` is the virtual pointer and keyboard, `share.rs` and `host.rs` are admission,
  the session and the devices allowed, `announce.rs` and `invite.rs` are how a Mac and an iPhone find this computer.
- **Viewing**: `csrc/hevc_decode.c` decodes with low delay and slice threads, and `src/render.rs` draws the planes
  through `wgpu` with Echo's BT.709 video-range matrix. `chrome.rs` and `chrome/` are the Mac app's window.

Both scripts run in a headless sway of their own, with a scratch identity and a port of their own, so neither
touches the desktop or the service that shares it.

What the tests set, and nothing else needs: `ECHO_FIND_SERVICE` names another Bonjour service than Echo's to look
for, `ECHO_SETTINGS` another settings file, `ECHO_APP_DIR` another copy of the window's files for `echo-app`, and
`ECHO_START=settings` opens the settings alone. For the window of a computer that is open: `ECHO_HOST_PORT` is the
port of this computer's own sharing, which its list shows and switches (a test names a scratch host's, or the switch
reaches the real service); `ECHO_APP` is the launcher it hands over to when it runs without Echo's window (empty for
none); `ECHO_PRETEND` (`locked`, `unlock`, `lid`, `recording`, `failed`, `waiting`, `watch-only`, `accessibility`,
`displays`) makes it show what a Mac in that state would have it show.

`connect --events` says each step as a JSON line (`connecting`, `code`, `waiting`, `open`, `ended`, `failed`,
`stopped`), and `ask` for what the person asked for in that window and Echo's own window does: `{"event":"ask",
"what":"open","id":…}` as it leaves for another computer, `"what":"pair"`, and `"what":"settings"`. An `ended` that
the other computer caused says `"by":"there"`, with `"why":"other-account"` where another account came in front on
it.
