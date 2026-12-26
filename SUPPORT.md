# Getting help with Echo

Setting up Echo for the first time? The [user guide](docs/using-echo.md) walks you through
pairing and permissions. If you're building Echo from source, start with the
[development guide](docs/development.md).

**If a device connected without your permission, turn off Share this Mac and
[report it privately](SECURITY.md).** You can also [report a conduct concern](CODE_OF_CONDUCT.md#report-a-concern)
without opening a public issue.

## I can't find my Mac

Make sure the Mac is awake, Echo is running and **Share this Mac** is on. It's fine to close
Echo's window. The app stays in the menu bar until you quit it.

- **On the same network**, check that both devices let Echo use the local network.
- **Over Tailscale**, check that both devices are online and on the same Tailscale network.
- **On an iPhone or iPad**, you can also [scan a code on your Mac](docs/using-echo.md#from-an-iphone-or-ipad).

## I can see the screen but can't click or type

If you're watching from a Mac, press **⌘ Esc** to take control. If that doesn't work, check two
things on the Mac you're sharing.

1. In **Settings → Devices**, check whether your device can control the Mac or just watch.
2. In **Settings → Permissions**, check whether macOS lets Echo click and type. The permission is
   called **Accessibility** or **Device Control and Data Access**, depending on your macOS version.

If the Mac is locked, unlock it there first. To unlock it from another device, you'll need
[separate permission](docs/using-echo.md#choose-what-a-device-can-do).

## I can't hear the Mac

Each connection starts muted. Try the speaker button above the picture. If you can't turn it on,
open **Settings → Devices** on the shared Mac and check that **Sound** is ticked in the **⋯** menu
beside your device. Sound stops while the Mac is locked.

## Echo says I need an update

Update the device named in the message. On a Mac, choose **Check for Updates…** in Echo's menu.
The [changelog](CHANGELOG.md) tells you which versions work together and when it matters which
Mac you update first.

## The picture lags

On the Mac showing the picture, choose **View → Show Stats**. Repeat the action that felt slow
and note both **Delay** numbers, along with **Frames**, **Picture** and **Round trip**.
If you report the problem, tell us what you were doing, how often it happens and whether you were
on the same network or using Tailscale. Those numbers usually tell us enough to get started.
You can leave out the screen recording.

## Ask a question or report a bug

Try [searching the issues](https://github.com/theiskaa/echo/issues) for the message you saw.
If you can't find an answer, [open an issue](https://github.com/theiskaa/echo/issues/new/choose).
Choose a blank issue for a question. For a bug, tell us which Mac you shared, the Echo and OS
versions on both devices, what you did and what you expected to happen.

**Issues are public.** Call your devices “Mac A” and “iPad”, for example. Leave out addresses,
network names, pairing codes, passwords, private file names and clipboard contents. Crop screenshots
to the part you want us to see and check them before uploading. Please don't post full logs.
