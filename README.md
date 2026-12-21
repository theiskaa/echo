# Echo

![macOS 26+](https://img.shields.io/badge/macOS-26%2B-lightgrey) ![iOS and iPadOS 26+](https://img.shields.io/badge/iOS%20%26%20iPadOS-26%2B-lightgrey) ![Swift 6](https://img.shields.io/badge/swift-6-orange) ![HEVC 4:4:4](https://img.shields.io/badge/video-HEVC%204%3A4%3A4-blue) ![QUIC](https://img.shields.io/badge/transport-QUIC-blueviolet) ![MIT](https://img.shields.io/badge/license-MIT-green)

Echo shows one of your Macs on another Mac, an iPhone or an iPad and lets you control it, straight between the two over Tailscale or your local network, with no account, cloud or server of its own.

The shared Mac captures its screen only when something changes and encodes it in hardware as HEVC with full 4:4:4 colour, so small text stays as sharp as on the screen itself. It learns how fast the link is from every frame and sends only what the link can carry right now, so a slow link lowers the frame rate instead of building a lag, and a still screen sharpens until text is crisp. Picture, input and control travel as separate streams on one encrypted QUIC connection, so your keys never wait behind video.

On an iPhone or iPad you point with your finger or with a trackpad under the picture, type with the on-screen keyboard or a Magic Keyboard, and reach ⌘, ⌥, ⌃, ⇧ and the arrows from a row of keys above it. On the iPhone the picture zooms to the text you type and follows it.

## Install

The Mac you want to use needs Apple silicon and macOS 26 or later, and so does any Mac you use it from. On each Mac, run this in Terminal:

```sh
curl --proto '=https' -fsSL https://echotail.net/install.sh | sh
```

It downloads Echo, checks the download's checksum, Apple's notarization and Echo's signature, and moves it into Applications, all without sudo. Or download the disk image from [echotail.net](https://echotail.net) and drag Echo to Applications.

Echo walks you through its permissions the first time, then opens its window whenever you open it from Spotlight, Finder or the Dock. Its menu bar item stays there too, with the window closed. It updates itself: when a new version is out, Echo says so and installs it when you click Update.

Echo for iPhone and iPad, for iOS and iPadOS 26 or later, will be open for public testing on TestFlight very soon. Once you have it, open it and pick your Mac from the list, or tap Scan Code and scan the code in Echo's Settings on the Mac, and they're paired.

## Encryption and privacy

Echo has no server of its own. Besides the devices you pair, Echo for Mac goes online only to check its update feed, a small file we sign, once a day when its window opens (turn this off in Settings, under About) and whenever you choose Check for Updates, and, when you click Update, to download the update and have macOS confirm that Apple notarized it. It installs an update only once its signature, notarization and version all check out. Echo for iPhone and iPad gets its updates from Apple, and uses the camera only to scan a pairing code. To find your Macs nearby, Echo also looks on your local network. The connection between your devices is QUIC, which always runs TLS 1.3, and each device proves itself in the handshake with its own P-256 key, made and kept in its Keychain and never leaving it. Over Tailscale the traffic also runs inside your tailnet's WireGuard tunnel.

The pairing code comes from both keys and random values one side commits to before seeing the other's, so no one in between can make two connections match, and after pairing each side accepts only the other's key. Input is never posted into Echo's own windows, nor while the shared Mac is locked, unless you let that device unlock it, as you add it or later in Settings on the shared Mac: then only the password typed for it in Echo reaches your own lock screen, and Echo never keeps it. Copies a password manager marks as private never cross, and nothing you type or copy is logged.
