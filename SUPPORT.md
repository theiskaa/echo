# Getting help with Echo

Start with the [user guide](docs/using-echo.md) for pairing, permissions and controls.
For help building from source, see the [development guide](docs/development.md).

**If a device gained access you didn't allow, turn off Share this Mac and
[report it privately](SECURITY.md).** For harassment or other conduct concerns, use the
[code of conduct](CODE_OF_CONDUCT.md#report-a-concern).

## Common questions

### Why isn't my Mac in the list?

On the Mac you want to open, make sure it's awake, Echo is running and **Share this Mac** is on.
Closing Echo's window leaves it running in the menu bar. Quitting Echo stops sharing.

- Nearby, check that both devices are on the same local network and that Echo has Local Network
  permission on each device.
- Away from home, check that both devices are online on the same Tailscale network.
- On an iPhone or iPad, try **Scan Code** with the code displayed on the shared Mac.
  [See the pairing steps](docs/using-echo.md#from-an-iphone-or-ipad).

### Why can I see the Mac but can't type?

On the Mac you're using, press **⌘ Esc** to take control. If Echo says **Watching only**, check
what the shared Mac allows for your device in **Settings → Macs**. On the shared Mac, check
**Settings → Sharing** for the permission to click and type. macOS calls this **Accessibility**
or **Device Control and Data Access**.

If the Mac is locked, unlock it there first. To unlock it from another device, you'll need
[separate permission](docs/using-echo.md#choose-what-a-device-can-do).

### Why is there no sound?

Each visit starts silent. On the shared Mac, open **Settings → Macs** and check **Sound** for the
device you're using. Then choose the speaker button above the picture. Sound stops while the Mac
is locked.

### Echo says one device needs an update. Which one?

Update the device Echo names. On a Mac, choose **Check for Updates…** in Echo's menu.
The [changelog](CHANGELOG.md) lists which releases work together and when the update order matters.

### What helps explain a delay?

On the Mac showing the picture, choose **View → Show Stats**. While repeating the slow action, note
the two **Delay** numbers, **Frames**, **Picture** and **Round trip**. Say what you were doing,
whether the devices were nearby or using Tailscale, and whether it happens every time. The numbers
are usually enough. You don't need to share a recording of your screen.

## Ask a question or report a bug

[Search existing issues](https://github.com/theiskaa/echo/issues) for the words Echo showed you.
If you don't find an answer, [open an issue](https://github.com/theiskaa/echo/issues/new/choose).
Use a blank issue for a question. For a bug, include the Echo and operating system versions on
both devices, which Mac was shared, the steps you took and what you expected to happen.

**Issues are public.** Use names like “Mac A” and “iPad”. Leave out addresses, network names,
pairing codes, passwords, private file names and clipboard contents. Crop screenshots to the
relevant control and review them before uploading. Avoid posting full logs.
