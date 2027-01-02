# Changelog

All notable changes to **Echo** are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html). Each release section summarizes the changes in that version.

## Mac [0.6.3] - 2027-01-02

A small release: pairing is quicker to find, and an iPhone or iPad that watches this Mac has less to do.

- **The devices found come first**: **Pair…** shows them at the top with **Pair**, then what to do for one that isn't there. Each list of them is called **Nearby**.
- **Try Again keeps your choice**: it opens the device the way you last chose, with **Watch** or **Take Control**. **Start in Control** decides only where you chose neither.
- **Settings says what comes later**: a device that has to ask shows that you choose what it may do when it asks.
- **Less work for your iPhone and iPad**: this Mac checks the connection 4 times a second instead of 20 unless a file is being sent. Nothing looks or feels different.
- **Install and updates**: as before. Macs on earlier versions work together with this one.

[0.6.3]: https://github.com/theiskaa/echo/releases/tag/mac/0.6.3

## Mac [0.6.2] - 2027-01-02

A small release: you choose what each of your devices may do here, at any time.

- **Choose what each device may do**: **Control**, **Sound** and **Unlock** are switches on each device in **Settings**, under **Devices**. A device you let in only to watch can be given control later. Turning **Control** off holds at once, even while that device is connected, and turns **Unlock** off with it.
- **The Pair page says each thing once**: while it is open, devices nearby show only on the page, and the one sharing switch is at the top of the sidebar. If Echo isn't allowed to look on your network, a button opens the place in System Settings to change that.
- **Buttons say what they do**: a device you haven't paired has **Pair**, and one that didn't answer has **Try Again**, where both said **Open**.
- **Connecting shows that something is happening**: when you set Echo up, rings go round its mark while it connects, or a small spinner turns where the window has no room for the mark.
- **Zooming out of another Mac**: the picture no longer has blank sides for a moment.
- **When the connection drops**: Echo says which device it's looking for, and for how long it keeps trying.
- **Install and updates**: as before. Macs on earlier versions work together with this one.

[0.6.2]: https://github.com/theiskaa/echo/releases/tag/mac/0.6.2

## Mac [0.6.1] - 2027-01-01

A small release that gets this Mac ready for the next iPhone and iPad beta.

- **This Mac's windows on your iPhone or iPad (beta)**: a card there shows a picture of each window open on this Mac. Tap one and it comes to the front, at the size it has.
- **Find anything on this Mac from Actions (beta)**: type on your iPhone or iPad to find a window, an app or a menu command of the app in front, and open it from there. As with the windows, only a device you let control this Mac can.
- **One word for each state**: Echo says **Sharing is on** or **Sharing is off** everywhere, in its window, in **Settings** and in the menu bar.
- **The first pairing is easier to see**: when you set Echo up, **Pair** is the button that stands out until a device is paired, then **Done**.
- **Updates**: while a device is connected, Echo says it will reopen when none is.
- **Install and updates**: as before. Macs on earlier versions work together with this one.

[0.6.1]: https://github.com/theiskaa/echo/releases/tag/mac/0.6.1

## Omarchy [0.2.1](https://github.com/theiskaa/echo/releases/tag/omarchy/0.2.1) - 2026-12-30

- **Opening a Mac on AMD and Intel graphics**: the window stayed black, with no picture and no buttons. It shows the Mac now. Thanks to [@rblalock](https://github.com/rblalock), who found it and fixed it.
- **Install and updates**: as before, the same line installs and updates. Devices you allowed stay allowed.

## Omarchy [0.2.0](https://github.com/theiskaa/echo/releases/tag/omarchy/0.2.0) - 2026-12-30

Sound and files cross both ways, and a device can unlock this computer.

- **Sound**: the speaker at the picture's upper right plays what the Mac plays. An iPhone, iPad or Mac hears this computer too, once you turn on **Sound** for it in Echo's settings, under **Devices**: everything this computer plays, and never the microphone. While a device hears it, Echo's panel in the bar says so and has **Stop Sound**.
- **Files and pictures**: copy them on one device and paste them on the other, drop them on the picture, or drag them out of it. An iPhone or iPad can send files and photos: they are saved in **Echo** in your Downloads folder, and a banner says which arrived. The picture and your typing go before files, and files cut off by a lost connection go on if it's back within about 2 minutes.
- **Unlock this computer from another device**: once you turn on **Unlock** for a device, it can type this computer's password while it's locked. Echo types it at the lock screen and never keeps it. Nothing else crosses while this computer is locked: no typing, no copies, no files and no sound.
- **Delete takes one character**: one tap of Delete on an iPhone or iPad could take out a whole sentence here.
- **Install and updates**: as before, the same line installs and updates. Devices you allowed stay allowed. **Sound** and **Unlock** are off for each until you turn them on, and that's done while no device is connected.
- **Not there yet**: a photo pasted as HEIC isn't taken; sent as a file, it is. [The guide](https://github.com/theiskaa/echo/blob/main/docs/omarchy.md) has the rest.

## Omarchy [0.1.0](https://github.com/theiskaa/echo/releases/tag/omarchy/0.1.0) - 2026-12-29

The first Echo for Omarchy 4. It has versions of its own from here on.

- **Open your Mac from Omarchy**: Echo's window lists your devices, on your network and over Tailscale. Pair once, and a click opens one. Watch it or control it, choose which of its displays you see, and copy text from one to the other.
- **Open this computer from another device (beta)**: a Mac, or the iPhone and iPad beta, can see and control an Omarchy computer once you allow it there. It needs an NVIDIA GPU with NVIDIA's driver. Without Tailscale, Omarchy's firewall keeps the devices on your network out: `sudo ufw allow 7678/udp` lets them in. It has been tried on few computers so far, so tell us how it goes.
- **In Omarchy's bar**: Echo's icon shows who is connected, and its panel has the code a phone scans, the switch that shares this computer, and Stop.
- **Passwords stay where they are**: what a password manager marks as a password is never sent to the other device.
- **Install and updates**: one command, `curl --proto '=https' -fsSL https://echotail.net/install.sh | sh`, on Intel, AMD and ARM computers. Nothing is built and nothing asks for `sudo`. Run it again to update.
- **Not there yet**: sound, files, and unlocking this computer from another device. [The guide](https://github.com/theiskaa/echo/blob/main/docs/omarchy.md) has the rest.

## Mac [0.6.0] - 2026-12-29

- **Echo runs on Omarchy too**: open an Omarchy computer from your Mac, or your Mac from it. Opening an Omarchy computer is in beta and needs an NVIDIA GPU there. It's listed beside your Macs, on your network and over Tailscale, and has an icon of its own.
- **Your devices**: Echo says device where the other computer may not be a Mac. **This Mac** is still this Mac.
- **Choose the display a Mac opens on**: a Mac with several displays always opened on its main one. Pick another in the display menu and turn on **Always Open on This Display**. Displays that share a name are numbered.
- **Sharing follows the account in front**: with two accounts on a Mac, Echo now shares the one in front, tells a connected device when that changes, and shares again once its own account is back.
- **Gestures say why they did nothing**: when the other device can't do Mission Control, Show Desktop or another gesture, Echo tells you, and what to check if it's a Mac.
- **Steadier on a poor connection**: a copy made just before the connection drops arrives once it's back, a key you hold as it drops comes up after 5 seconds rather than 30, and the picture gets sharp again by itself after a slow moment.
- **Files**: receiving a large file no longer fills the memory, a folder with two names that differ only in case says so before anything is sent, and the card says how many files failed.
- **Updates**: Echo checks that it can finish an update before it downloads one.
- **Easier to read and to hear**: buttons and choices stand out more, **On** beside a permission opens its list in System Settings, and VoiceOver reads the pairing prompt and the banner as they appear.
- **Install and updates**: as before.

[0.6.0]: https://github.com/theiskaa/echo/releases/tag/mac/0.6.0

## Mac [0.5.0] - 2026-12-26

- **A welcome for a new Mac**: the first time you open Echo, its window says what Echo does and takes you through three short pages: whether to share this Mac or only see others, the permissions macOS asks you to turn on, and adding your iPhone, iPad and other Macs. The permissions are done in order, with one button that opens the next one to turn on, and **Not Now** goes on without them. **Not Now** on the first page skips all of it, and **Finish setting up** in the sidebar brings it back until this Mac is shared or something is paired. On the last page Echo keeps looking for your other Macs by itself, so one you just turned sharing on for shows up without a click.
- **Echo opens with its mark**: a short opening plays when you open Echo, and ends on the window, already there. It doesn't play when Echo opens at login or reopens itself after an update or a permission. With Reduce Motion on, the mark stands still and the window fades in.
- **Open a Mac from the list**: double-click a Mac in the sidebar or press **Return** to open it, and move through the list with the arrow keys. **Open** is now in the same place on every Mac's page. An offline Mac's page says what to check on it, and **Look Again** tries to find it.
- **New keys**: press **⌘N** anywhere in Echo to pair another Mac, **⌘O** to open the Mac you picked and **⌘R** to look for your Macs again. They're in the menus too, with a new **File** menu that also has **Close**. With a Mac open, **⌘N** and **Pair…** ask before leaving it. While you control a Mac, Echo's keys go to that Mac, all but the control shortcut and **⌃⌘K**. If its picture pauses, **⌘W** and **⌘Q** no longer close Echo. If you had chosen **⌘N**, **⌘O**, **⌘R** or **⌘6** as your control shortcut, it's **⌘ Esc** again, and you can choose another in **Settings**. **Command Palette…** in the **View** menu is now called **Actions**, as on iPhone and iPad.
- **Pairing where you expect it**: **Pair…** is right under your Macs, and Macs nearby that you haven't paired have their own list, each with **Pair**. **⌘N** opens the same page. When the code for an iPhone or iPad stops, or sharing is off, the sheet says so and has one blue button for what to do next.
- **A list you can trust**: a Mac that didn't answer says **Can't reach** right away, until Echo hears from it again. If **Local Network** is off for Echo, the pairing page says so and where to turn it on.
- **What sharing needs, and the button that fixes it**: when a permission is off, the sidebar and the menu bar panel say which one, what your other devices can't do without it, and have **Allow…** to turn it on. The steps beside System Settings say what each permission is for.
- **A shorter question when a device asks to open this Mac**: the switches that let it hear or unlock this Mac say what that allows once you turn them on. Pressing **Return** no longer lets the device in, so you can't allow one by accident while you type.
- **Cancel stays put while you connect**: it's in the window's top right corner from the first moment until the other Mac lets you in.
- **Back in control after a lost connection**: if the connection drops while you control a Mac, **Try Again** takes you back to controlling it, where it used to open watching.
- **Typing that gets through a stalled connection**: when the connection to this Mac stops for a moment while you control it, what you typed still arrives, in order, as long as the same text field is in front. Clicks and shortcuts that arrive late are left out, so nothing happens in the wrong place.
- **Clearer words when a Mac can't be reached**: the message says what to check on that Mac, and when asking to open one wasn't answered, that it may have been turned down.
- **Controls that fit a smaller window**: when there isn't room for all of them, the display, the picture's size, stats and full screen move into one **⋯** menu, and **Disconnect** is never cut off.
- **Open Echo from the menu bar**: choose **Open Echo** there to bring back a window you closed. The panel lists up to five Macs and says how many more are in Echo.
- **A redesigned Settings window**: this Mac is at the top of the sidebar, with the switch to share it right there. Click it and its page shows a picture of your Mac, its name, whether it's shared and how many devices can open it, with **Edit…** for its name and icon. Under that, one card pairs an iPhone or iPad, and another has two tiles for what new devices can do: **Watch**, or **Watch and control**. Under this Mac are **General**, **Devices**, **Picture**, **Keyboard** and **Permissions**, and a dot beside **Permissions** says when Echo needs one. **Devices** has a card for everything you've paired. It says whether the device has to ask before it opens this Mac, and shows what it may do: **Control** or **Watch**, **Sound** and **Unlock**. The **⋯** menu on a card turns **Sound** and **Unlock** on or off, and has **Don't Let It Open This Mac…**, **Stop Opening It from Here…**, or both. **Picture** shows what the stats look like above their switch, and **Save Energy** shows how far it slows the picture in Low Power Mode or Low Data Mode: from 60 frames a second to 30. **Keyboard** shows the control shortcut as large keys, and a small picture of what **Send system shortcuts** and **Zoom to Type** do. **Permissions** has a card for each one, with **On** or **Allow…**, and the steps to turn one on. Echo's version, updates and **Open at login** are in **General**, with **Check Now**. Search is gone, and the window has one size. Use **⌘1** to **⌘6** or the up and down arrow keys to change pages, and **⌘[** and **⌘]** to go back and forward.
- **Start in Control**: turn it on in **Settings › Keyboard** and every Mac you open is yours to control from its first picture, with no click on **Control** or press of the control shortcut first. It's off unless you turn it on. A Mac that only lets this one watch is still watched, a locked Mac is controlled once it's unlocked, and **Watch** or the control shortcut gives control back as always. Echo for iPhone and iPad has the same switch in its **Settings**, and the button that opens your last Mac then says **Control** instead of **Watch**.
- **Choose the status color**: **Settings › General** has nine colors for what shows that Macs are connected, and a small picture of each place the color shows: Echo's icon in the menu bar, the outline round a Mac you control, the **Control** button, and the device using this Mac. The menu bar icon now stands on that color while you have another Mac open too, not only while someone uses this one. It starts as your Mac's own accent color.
- **Quicker and lighter**: Echo's window opens in about half the time. A move of the pointer goes to the other Mac at once, where it could wait for the screen's next refresh, and resizing the window over a picture is smoother. While nothing happens on the screen, the Mac you control does much less, and so does this one with sound on. Closing Echo's window while it's still connecting or looking for Macs no longer leaves it using power.
- **Only you use the Mac you're viewing**: while another device controls this Mac, nothing it types, clicks or drags goes on to a Mac you have open in Echo here, and what it copies stays off that Mac until you use the window yourself. Echo also hides that Mac's picture until you use the window yourself, so a screenshot taken from the other device doesn't show it.
- **Echo no longer closes by itself on macOS 26**: it could when you disconnected from a Mac, or when the connection to one stalled. A rarer crash is gone too, on any macOS, when another device hung up just as it connected to this Mac.
- **Fixes**: **Disconnect** answers a click again when a message covers the picture; the note that another device opened this Mac shows once you unlock it, and stays up when you hide Echo; opening Echo a second time brings the first one forward, and **Reopen** no longer leaves the old one open beside the new one; ⌘ is no longer left held on the other Mac after a paste that waited behind files; when only some of the files you dropped could be saved, Finder shows what's left; a name you give a Mac while Echo updates is kept; an update no longer asks for access to removable volumes, or fails without it; Echo no longer crashes when a visit ends right after a new picture; and on macOS 27, a click from a device that controls this Mac no longer opens Echo's menu bar panel.
- **Install and updates**: as before. Macs on 0.2.0, 0.3.0 and 0.5.0 work together. **Start in Control** goes by the Mac you connect from, so that's the one that needs 0.5.0. Earlier versions offer this update when you choose **Update**.

[0.5.0]: https://github.com/theiskaa/echo/releases/tag/mac/0.5.0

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
