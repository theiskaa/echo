# Echo

![macOS 26+](https://img.shields.io/badge/macOS-26%2B-lightgrey) ![iOS and iPadOS 26+](https://img.shields.io/badge/iOS%20%26%20iPadOS-26%2B-lightgrey) ![Omarchy 4](https://img.shields.io/badge/Omarchy-4-lightgrey) ![Swift 6](https://img.shields.io/badge/swift-6-orange) ![HEVC 4:4:4](https://img.shields.io/badge/video-HEVC%204%3A4%3A4-blue) ![QUIC](https://img.shields.io/badge/transport-QUIC-blueviolet) ![MIT](https://img.shields.io/badge/license-MIT-green)

Echo lets you see and control your Mac from another Mac, an iPhone, an iPad or an
[Omarchy](docs/omarchy.md) computer. In beta, it opens an Omarchy computer from your other
devices too.

Say you're on your MacBook and need a file from your Mac mini. Open the mini in Echo, find the
file and drag it straight out of the window onto your MacBook. Your devices connect directly over
your local network or Tailscale. There's no Echo account to set up.

On Apple silicon, Echo keeps the full Retina resolution and uses your Mac's
hardware HEVC encoder with 4:4:4 colour. If the connection slows down, Echo sends fewer frames
to keep up with what you're doing. Clicks and keystrokes travel separately from the video.
Once the screen is still, Echo sharpens the picture and stops sending video until something changes.

## Install

| Device | Requirements | What you can do |
| --- | --- | --- |
| Mac | Apple silicon and macOS 26 or later | Share this Mac, open another computer, or both |
| Omarchy | Omarchy 4 on an Intel, AMD or ARM processor; an NVIDIA GPU to share it | Share this computer, open a Mac, or both |
| iPhone | iOS 26 or later | Open and control a Mac or an Omarchy computer |
| iPad | iPadOS 26 or later | Open and control a Mac or an Omarchy computer |

The [experimental Intel build](docs/development.md#building-for-an-intel-mac) runs on macOS 26.
It shares at up to 4K with 4:2:0 colour.
The Mac download and the script's Mac installer are for Apple silicon.

On each Apple silicon Mac, [download Echo](https://echotail.net), open the disk image and drag Echo into
Applications. On Omarchy, or if you prefer Terminal on your Mac, run this command. You can
[read the install script](https://echotail.net/install.sh) first.

```sh
curl --proto '=https' -fsSL https://echotail.net/install.sh | sh
```

The script installs the Echo made for the computer it runs on. It checks the download's checksum,
and on a Mac Echo's signature and Apple's notarization, before it installs anything. It doesn't
need `sudo`.

Echo for iPhone and iPad is in beta, on TestFlight. [Sign up on the
site](https://echotail.net/#testflight), then
[pair it with your Mac](docs/using-echo.md#from-an-iphone-or-ipad). You can tap directly on the
picture or use the trackpad below it. On iPhone, Echo can zoom in and follow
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
you're connecting to the device you paired with. Each device keeps its own key: in its
Keychain, or on Omarchy in a file only your account can read.

You decide which devices can hear your computer's sound or unlock it. Both permissions are off by
default. Echo never saves your password or logs what you type or copy. Anything your password
manager marks as private stays on the device where you copied it.

Echo for Mac checks for updates when you open its window. Once a check gets through, it doesn't
check again by itself for a day. You can turn this off in **Settings → General** or choose
**Check for Updates…** at any time. Click **Update** to download a new version. On iPhone and
iPad, updates come through Apple.

Read [how Echo checks devices and updates](docs/architecture.md#pairing-and-updates) or see
[what stays on your devices](https://echotail.net/privacy). Please [report security concerns privately](SECURITY.md).

## Omarchy

Echo also runs on [Omarchy](https://omarchy.org). Your iPhone, iPad or Mac opens the computer, and
the computer opens your Mac. Echo sits in Omarchy's bar and among its apps, and shares the computer
from login on. Sharing it is in beta and needs an NVIDIA GPU. [One command](#install) installs it,
and the same command updates it.

[Echo on Omarchy](docs/omarchy.md) says what it needs, how to set it up and how to connect each
device. The program is in [`linux/`](linux/README.md).

## Contribution

A [bug report](SUPPORT.md#ask-a-question-or-report-a-bug) with steps we can follow is a big help.
If you had to figure out a step the guide missed, we'd love to hear how you did it.

You can build Echo and run the tests on a single Mac. The [development guide](docs/development.md)
walks you through your first test. To see how a frame gets from one screen to the other, start
with [How Echo works](docs/architecture.md).

[Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Get help](SUPPORT.md) ·
[MIT license](LICENSE)
