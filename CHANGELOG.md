# Changelog

All notable changes to **Echo** are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html). Each release section summarizes the changes in that version.

## Mac [Unreleased]

- **A welcome for a new Mac**: the first time you open Echo, its window takes you through three short pages: whether to share this Mac or only see others, the permissions macOS asks you to turn on, and adding your iPhone, iPad and other Macs. **Skip for now** leaves it at any time, and **Finish setting up** in the sidebar brings it back until this Mac is shared or something is paired. On the last page Echo keeps looking for your other Macs by itself, so one you just turned sharing on for shows up without a click.
- **Echo opens with its mark**: a short opening plays when you open Echo, and ends on the window, already there. It doesn't play when Echo opens at login or reopens itself after an update or a permission. With Reduce Motion on, the mark stands still and the window fades in.
- **Open a Mac from the list**: double-click a Mac in the sidebar or press **Return** to open it, and move through the list with the arrow keys. **Open** is now in the same place on every Mac's page. An offline Mac's page says what to check on it, and **Look Again** tries to find it.
- **New keys**: press **⌘N** anywhere in Echo to pair another Mac, **⌘O** to open the Mac you picked and **⌘R** to look for your Macs again. They're in the menus too, with a new **File** menu that also has **Close**. With a Mac open, **⌘N** and **Pair…** ask before leaving it. While you control a Mac, Echo's keys go to that Mac, all but the control shortcut and **⌃⌘K**. If its picture pauses, **⌘W** and **⌘Q** no longer close Echo. If you had chosen **⌘N**, **⌘O** or **⌘R** as your control shortcut, it's **⌘ Esc** again, and you can choose another in **Settings**. **Command Palette…** in the **View** menu is now called **Actions**, as on iPhone and iPad.
- **Pairing where you expect it**: **Pair…** is right under your Macs, and Macs nearby that you haven't paired have their own list, each with **Pair**. When the code for an iPhone or iPad stops, or sharing is off, the sheet says so and has one blue button for what to do next.
- **What sharing needs, and the button that fixes it**: when a permission is off, the sidebar says which one, what your other devices can't do without it, and has **Allow…** to turn it on. The steps beside System Settings say what each permission is for.
- **A shorter question when a device asks to open this Mac**: the switches that let it hear or unlock this Mac say what that allows once you turn them on. Pressing **Return** no longer lets the device in, so you can't allow one by accident while you type.
- **Cancel stays put while you connect**: it's in the window's top right corner from the first moment until the other Mac lets you in.
- **Controls that fit a smaller window**: when there isn't room for all of them, the display, the picture's size, stats and full screen move into one **⋯** menu, and **Disconnect** is never cut off.
- **Open Echo from the menu bar**: choose **Open Echo** there to bring back a window you closed. The panel lists up to five Macs and says how many more are in Echo.
- **A redesigned Settings window**: Settings now looks like Echo's main window, with its sections in the same sidebar and each page on the same card. **Settings › Macs** has one card for each device you've paired, with **Sound** and **Unlock** as buttons that say whether they're on. The **⋯** menu on a card has **Don't Let It Open This Mac…**, **Stop Opening It from Here…**, or both.

## Mac [0.3.0] - 2026-12-21

- **Unlock this Mac from your iPhone, iPad or another Mac**: when this Mac is locked, a paired device you allowed can type its password in Echo, and Echo types it at your own lock screen, then Return, and the picture comes back. Echo never keeps the password. It's off for every device until you turn on **Unlock** for it, in **Settings › Macs** or as you let it in, and only for a device that's remembered and may control this Mac. While this Mac is locked, copying, pasting, files and sound stay closed to every device.
- **Sound and Unlock when you add a device**: the prompt that lets a Mac in and the sheet that pairs an iPhone or iPad ask whether it may hear this Mac and whether it may unlock it, both off unless you turn them on.
- **A locked Mac says why**: when you can't unlock the Mac you're viewing, Echo says whether that Mac doesn't allow this device to, only lets it watch, or needs Accessibility turned on for Echo, and where to change it. A Mac whose lid is closed with nothing keeping it awake says so instead of showing a stale picture.
- **Install and updates**: as before. Macs on 0.2.0 and 0.3.0 work together; unlocking needs 0.3.0 on the Mac you unlock. Echo 0.2.0 offers this update when you choose **Update**.

[0.3.0]: https://github.com/theiskaa/echo/releases/tag/mac/0.3.0

## Mac [0.2.0] - 2026-12-19

**Update the Mac you connect to first, then this one.** Macs still on 0.1.0 can't connect to this version or to the iPhone and iPad app, because the way Echo talks between devices changed. Once both Macs are on 0.2.0, nothing else changes about pairing: your paired Macs stay paired.

- **Use this Mac from your iPhone or iPad**: turn on sharing in Echo and the new Echo for iPhone and iPad can find this Mac, pair with a code and open it, at home or over Tailscale. **Pair…** in the sidebar shows a QR code the iPhone or iPad scans to pair, and lists the Macs nearby to pair with. Echo also sends this Mac's Tailscale address, so a Mac paired at home can be reached from anywhere.
- **Sound from the shared Mac**: a speaker button at the top right of the picture turns on the other Mac's sound. It's off at every new connection, and while it's off nothing is captured or sent. Echo's own sounds stay out and the microphone is never used. Sound travels apart from the picture and your keys, so it can't slow them.
- **Pinch and ⌘ + scroll to zoom**: zoom the picture with a pinch on the trackpad, or hold ⌘ and scroll. A paired Mac's page now shows its facts, such as its name, address and when you last connected.
- **A palette of actions**: press ⌘K while viewing a Mac for its actions in one list, including **Send Files…**, **Send Photos…** and bringing over what you copied there. Actions that don't apply say why.
- **Copy and paste of pictures and files**: copy a picture or files on one Mac and paste them on the other, in either direction. Echo sends them once you paste, and a copy you let go of before pasting is dropped. Files you send while watching land in **Downloads/Echo**, and a Mac that's only being watched can still receive them.
- **Keys that behave**: a held ⌘ or ⌃ shortcut no longer repeats, held keys repeat at the pace the shared Mac uses, and every held key is let go when control goes off or the link drops, so nothing stays pressed on the other Mac.
- **Zoom to Type in web apps**: zooming to the text you type now finds the text field in browsers and web-based apps, not only in native apps.
- **A steadier connection**: after a short drop, Echo reconnects and brings the picture back instead of ending the visit, and a reconnect that can't succeed ends instead of spinning. Typing on a slow link shows letters sooner, and the screen sharpens once you pause.
- **A new Settings window**: Settings now looks like a Mac settings window, with **⌘1**, **⌘2** and so on to jump between its pages and **⌘[** and **⌘]** to go back and forward. The menu bar panel and the main window open and move more smoothly.
- **Says which Mac needs updating**: when two Macs run versions that can't talk to each other, Echo says which one to update.
- **Fixes**: pairing messages now time out instead of leaving the code screen waiting; a display switch no longer lets taps and keys land on the old display; interrupted file transfers resume more reliably, and a file transfer stops when the shared Mac locks; copies a password manager marks as private still never cross.
- **Install and updates**: as in 0.1.0. Run `curl --proto '=https' -fsSL https://echotail.net/install.sh | sh`, or download the disk image from [echotail.net](https://echotail.net). Echo 0.1.0 offers this update when you choose **Update**.

[0.2.0]: https://github.com/theiskaa/echo/releases/tag/mac/0.2.0

## Mac [0.1.0] - 2026-12-08

The first release. Echo shows one of your Macs on another and lets you control it, straight between the two over Tailscale or your local network, with no account, cloud or server of its own. It's a small native app, 11 MB installed, for Macs with Apple silicon and macOS 26 or later on both sides.

- **Every Mac in one window**: Echo finds the Macs on your tailnet and your local network and lists them in its sidebar. Pick one and choose **Open**; a Mac you've paired before opens straight away. **This Mac** in the sidebar turns sharing on or off, and Echo's menu bar item stays while its window is closed.
- **Pair once with a code**: the first time, both Macs show the same code. Choose **They Match**, and the other Mac asks whether to allow yours, whether it may control it and whether to remember it. After pairing, each Mac accepts only the other's key, kept in its Keychain.
- **Sharp text over a slow link**: the shared Mac captures its screen only when something changes and encodes it in hardware as HEVC with full 4:4:4 colour, so 1-px text keeps its edges. Echo learns how fast the link is from every frame and sends only what it can carry now, so a slow link lowers the frame rate instead of building a lag, and a still screen sharpens. View at **Fit** or **100%**, choose which display to see, or go full screen.
- **Watch or control**: ⌘Esc, or a shortcut you choose, gives your keyboard and pointer to the other Mac, its keyboard shortcuts included, and gives them back. The shared Mac shows which Mac is connected, with **Stop**. Input stops at its lock screen, and Echo keeps its own controls off limits to the other Mac.
- **Files and the clipboard, both ways**: drop files on the picture and they land where you let go, or drag files out of the picture into Finder. Press ⌘V into the picture, or copy there and paste here. A card shows each transfer's progress, with **Cancel**. Each 1 MiB block goes raw, LZFSE or LZMA, whichever lands first at the current pace, and after a drop the receiver proves what it holds with SHA-256, so an interrupted transfer resumes and anything changed starts from zero. Items a password manager marks as private never cross, and nothing you copy or type is logged.
- **Your Macs, your names**: give each Mac a name and icon you recognize. Rename another Mac just for yourself, or rename this Mac to change how it appears to the others.
- **Encrypted, with no Echo server**: picture, input and control travel as separate streams on one QUIC connection (UDP port 7678), so your keys never wait behind video. QUIC always runs TLS 1.3, each Mac proves itself with its own P-256 key, and over Tailscale the traffic also runs inside your tailnet's WireGuard tunnel. The pairing code comes from both keys and from random values one side commits to before seeing the other's, so no one in between can make two connections match.
- **Install and updates**: `curl --proto '=https' -fsSL https://echotail.net/install.sh | sh` checks the download's checksum, Apple's notarization and Echo's signature, and moves Echo into Applications without sudo. Or download the disk image from [echotail.net](https://echotail.net). Echo checks its signed update feed once a day when its window opens (turn this off in **Settings**, under **About**) and installs an update when you choose **Update**, once its signature, notarization and version check out.

[0.1.0]: https://github.com/theiskaa/echo/releases/tag/v0.1.0
