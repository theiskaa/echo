# Echo

![macOS 26+](https://img.shields.io/badge/macOS-26%2B-lightgrey) ![iOS and iPadOS 26+](https://img.shields.io/badge/iOS%20%26%20iPadOS-26%2B-lightgrey) ![Swift 6](https://img.shields.io/badge/swift-6-orange) ![HEVC 4:4:4](https://img.shields.io/badge/video-HEVC%204%3A4%3A4-blue) ![QUIC](https://img.shields.io/badge/transport-QUIC-blueviolet) ![MIT](https://img.shields.io/badge/license-MIT-green)

See and control your Mac from another Mac, an iPhone or an iPad. Echo connects your devices
directly over your local network or Tailscale. You don't need an Echo account, and your screen
never passes through an Echo server.

Echo keeps small text readable with full Retina resolution and hardware-encoded HEVC 4:4:4 colour.
On a slow connection, it sends fewer frames so you see the latest change sooner. When the screen
stops changing, Echo sharpens the picture and stops sending video. Your clicks and keystrokes travel
separately from the picture.

## Install

| Device | Requirements | What you can do |
| --- | --- | --- |
| Mac | Apple silicon and macOS 26 or later | Share this Mac, open another Mac, or both |
| iPhone | iOS 26 or later | Open and control a Mac |
| iPad | iPadOS 26 or later | Open and control a Mac |

On each Mac, [download the disk image](https://echotail.net) and drag Echo into Applications.
You can also [read the installer](https://echotail.net/install.sh) and run it from Terminal.

```sh
curl --proto '=https' -fsSL https://echotail.net/install.sh | sh
```

The installer checks the download's checksum, Apple's notarization and Echo's signature before moving
the app into Applications. It runs without `sudo`.

Public testing for iPhone and iPad is planned through TestFlight. If you already have the app,
[follow the mobile pairing steps](docs/using-echo.md#from-an-iphone-or-ipad). You can point by
touch or use a trackpad, and the iPhone can zoom in and follow the text as you type.

## Open your first Mac

1. On the Mac you want to use, open Echo and turn on **Share this Mac**. Follow the prompts for
   screen recording and, if you want to click and type, permission to control the Mac.
2. On the other Mac, choose **Pair…** in the sidebar and select the Mac you want to open.
3. Compare the codes on both screens. If they match, choose **They Match** on the Mac you're using,
   then review the permissions and click **Allow** on the Mac you're sharing.
4. Press **⌘ Esc** to take control or give it back. Choose **Disconnect** to leave. Anyone at the
   shared Mac can click **Stop** in the banner.

The [user guide](docs/using-echo.md) covers sound, files, keyboard shortcuts and how to revoke access.

## Encryption and privacy

Each device keeps its own identity in its Keychain. Echo encrypts the connection between the devices
and checks the identity you paired with. A device needs separate permission to hear sound or unlock
the Mac. Both are off by default. Echo never stores the password or logs what you type or copy.
Clipboard items marked as private by a password manager stay on the device.

Echo for Mac checks a signed update feed when you open the window, at most once a day, unless you
turn off automatic checks in **Settings → About**. You can also choose **Check for Updates…**.
Click **Update** to download a new version. On iPhone and iPad, updates come through Apple.

Read [how pairing and updates work](docs/architecture.md#pairing-and-updates) and the
[privacy policy](https://echotail.net/privacy). Please [report security concerns privately](SECURITY.md).

## Contribution

Echo is a Swift 6 package built with Apple frameworks. Start with the [architecture guide](docs/architecture.md)
to see how a picture gets from one screen to another, or the [development guide](docs/development.md)
to run your first test. You can work on most of Echo with one Mac.

[Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Get help](SUPPORT.md) ·
[MIT license](LICENSE)
