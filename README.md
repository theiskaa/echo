# Echo

![macOS 26+](https://img.shields.io/badge/macOS-26%2B-lightgrey) ![iOS and iPadOS 26+](https://img.shields.io/badge/iOS%20%26%20iPadOS-26%2B-lightgrey) ![Swift 6](https://img.shields.io/badge/swift-6-orange) ![HEVC 4:4:4](https://img.shields.io/badge/video-HEVC%204%3A4%3A4-blue) ![QUIC](https://img.shields.io/badge/transport-QUIC-blueviolet) ![MIT](https://img.shields.io/badge/license-MIT-green)

Echo lets you see and control your Mac from another Mac, an iPhone or an iPad.

Say you're on your MacBook and need a file from your Mac mini. Open the mini in Echo, find the
file and drag it straight out of the window onto your MacBook. Your devices connect directly over
your local network or Tailscale. There's no Echo account to set up.

Small text stays sharp because Echo keeps the full Retina resolution and uses your Mac's
hardware HEVC encoder with 4:4:4 colour. If the connection slows down, Echo sends fewer frames
to keep up with what you're doing. Clicks and keystrokes travel separately from the video.
Once the screen is still, Echo sharpens the picture and stops sending video until something changes.

## Install

| Device | Requirements | What you can do |
| --- | --- | --- |
| Mac | Apple silicon and macOS 26 or later | Share this Mac, open another Mac, or both |
| iPhone | iOS 26 or later | Open and control a Mac |
| iPad | iPadOS 26 or later | Open and control a Mac |

On each Mac, [download Echo](https://echotail.net), open the disk image and drag Echo into
Applications. If you prefer Terminal, you can [read the install script](https://echotail.net/install.sh)
and run it with this command.

```sh
curl --proto '=https' -fsSL https://echotail.net/install.sh | sh
```

The script checks the download's checksum, Echo's signature and Apple's notarization before
moving the app into Applications. It doesn't need `sudo`.

We're planning a public TestFlight beta for iPhone and iPad. If you already have a build,
[here's how to pair it with your Mac](docs/using-echo.md#from-an-iphone-or-ipad). You can tap
directly on the picture or use the trackpad below it. On iPhone, Echo can zoom in and follow
the text as you type.

## Connect two Macs

For the first connection, keep both Macs within reach. Here's how to use a Mac mini from a MacBook.

1. **On the Mac mini**, open Echo and turn on **Share this Mac**. Follow the prompts to let Echo
   show the screen and accept clicks and keystrokes.
2. **On the MacBook**, open Echo and click **Pair** beside the Mac mini in the sidebar. The first
   time you open Echo, you'll find **Pair** on the last page of its introduction instead.
3. Compare the six digits on both screens. If they match, click **They Match** on the MacBook.
   On the Mac mini, choose what the MacBook can do and click **Allow**.
4. On the MacBook, press **⌘ Esc** to take control. Press it again to give control back.

Choose **Disconnect** on the MacBook or click **Stop** in the banner on the Mac mini to end the
connection. The [user guide](docs/using-echo.md) covers sound, file transfers, shortcuts and how
to remove a device.

## Encryption and privacy

Your screen never passes through an Echo server. Echo encrypts the connection and checks that
you're connecting to the device you paired with. Each device keeps its own key in its Keychain.

You decide which devices can hear your Mac's sound or unlock it. Both permissions are off by
default. Echo never saves your password or logs what you type or copy. Anything your password
manager marks as private stays on the device where you copied it.

Echo for Mac checks for updates when you open its window. Once a check gets through, it doesn't
check again by itself for a day. You can turn this off in **Settings → General** or choose
**Check for Updates…** at any time. Click **Update** to download a new version. On iPhone and
iPad, updates come through Apple.

Read [how Echo checks devices and updates](docs/architecture.md#pairing-and-updates) or see
[what stays on your devices](https://echotail.net/privacy). Please [report security concerns privately](SECURITY.md).

## Linux / Omarchy Viewer (`echo-linux`)

This fork adds a native Linux viewer ([`linux/`](linux/README.md)) so you can view and control Macs running **stock Echo** from Linux (Wayland / Hyprland / Omarchy) with full 4:4:4 Retina clarity and low latency.

### Quick Install (Omarchy / Arch Linux)

```sh
sudo pacman -S --needed ffmpeg wl-clipboard libsecret wayland-protocols tailscale rust
git clone https://github.com/rblalock/echo.git
cd echo
./linux/install-omarchy.sh
```

`install-omarchy.sh` builds `echo-linux`, installs `~/.local/bin/echo-linux`, extracts Echo's app icon, and adds **Echo** to your app launcher (`SUPER + SPACE` → **Echo**).

### Features

- **Native Launcher Window:** Opens a standalone Wayland window listing your Tailscale Macs with live online, paired, and unlock-login status. First-time 6-digit pairing and optional unlock login happen right inside the window before transitioning into the live session.
- **4:4:4 HEVC & Low Latency:** Zero-frame-delay HEVC 4:4:4 decoding (`libavcodec`) with direct Vulkan BT.709 YCbCr → RGB rendering (`wgpu`).
- **Keyboard Shortcut Passthrough:** Grabs Wayland/Hyprland shortcuts while focused so `Super+C`, `Super+V`, `Super+W`, `Super+Space`, `Super+Tab`, etc. go straight to the Mac as `⌘` shortcuts. Tap **`Right Ctrl`** (or **`Ctrl+Alt+Shift+G`**) at any time to release shortcuts back to Linux.
- **Top-Edge Hover Bar:** Move your cursor to the top-center edge to reveal controls for keyboard grab, **Fit / 1:1 Retina** scaling (with cursor-follow panning), clipboard sync, multi-display switching, `Cmd` modifier mapping (`Super` / `Alt`), live FPS/RTT stats, fullscreen, and close.
- **Unlock Locked Macs:** Supports Echo 0.3.0+'s native lock-screen unlock (turn on **Unlock** for your Linux device in Echo's **Settings → Macs**), with automatic fallback to Apple Screen Sharing when needed. Click the key icon (or press `L`) in the launcher to save your macOS login in your Linux system keyring.
- **Clipboard & Drag-and-Drop:** `⌘V` pushes your Wayland clipboard to the Mac, unfocusing pulls text copied on the Mac back to Linux, and dropping local files or folders onto the window sends them to the Mac.

See [`linux/README.md`](linux/README.md) for the full CLI reference and technical details.

## Contribution

A [bug report](SUPPORT.md#ask-a-question-or-report-a-bug) with steps we can follow is a big help.
If you had to figure out a step the guide missed, we'd love to hear how you did it.

You can build Echo and run the tests on a single Mac. The [development guide](docs/development.md)
walks you through your first test. To see how a frame gets from one screen to the other, start
with [How Echo works](docs/architecture.md).

[Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Get help](SUPPORT.md) ·
[MIT license](LICENSE)
