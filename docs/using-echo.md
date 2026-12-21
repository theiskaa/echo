# Using Echo

The Mac whose screen you want to see is the **shared Mac**. It can be on the same local network as
the device in your hand, or both devices can be on your Tailscale network. Only the Mac you want to
open needs sharing turned on.

## Prepare the shared Mac

[Install Echo](../README.md#install), open it and turn on **Share this Mac**. Echo stays in the menu
bar when you close its window. Start with both devices within reach so you can approve the first
connection yourself.

| What you want to do | What to allow on the shared Mac |
| --- | --- |
| See its screen | Screen & System Audio Recording |
| Click and type | Accessibility, called Device Control and Data Access on newer versions of macOS |
| Find devices nearby | Local Network when asked |

Review permissions in **Echo → Settings → Sharing**. If Echo offers **Reopen** after a change, use
it so the change takes effect.

## From another Mac

Choose **Pair…** in the sidebar and pick the shared Mac. When both Macs show a code, compare all
six digits. If they differ, choose **They Don't Match** and decline the request. If they match,
choose **They Match** on the Mac you're using and **Allow** on the shared Mac after reviewing the
[permissions](#choose-what-a-device-can-do).

Once paired, select the Mac in the sidebar and choose **Open**. Press **⌘ Esc** to switch between
watching and controlling. You can change the shortcut in Settings.

## From an iPhone or iPad

1. On the shared Mac, open Echo's menu bar item and choose **Pair iPhone or iPad…**.
2. In Echo on your device, tap **Scan Code** and point the camera at the code on the Mac.
3. Wait for your device to say **Click Allow**. Review the request on your Mac and click **Allow**
   if you started it. Keep the code private.
4. Select the Mac on your device to open it.

Without a camera, choose a Mac from the list or enter its Tailscale name. Follow the prompts to
compare codes on both screens.

Touch the picture to point, or use the trackpad below it. You can type with the onscreen keyboard
or a hardware keyboard. On the extra row of keys, tap a modifier such as **⌘** once for the next key
or twice to lock it. On iPhone, **Settings → Keyboard → Zoom to Type** makes the picture follow
where you're typing.

To choose where files you send or paste land on the Mac, open **Settings → Macs → Files** on your
iPhone or iPad. Pick **Place where I'm working** or **Save to Downloads/Echo**. Files dragged onto
the picture land where you drop them.

## Choose what a device can do

If you let a MacBook open your iMac, the iMac still needs your approval to open the MacBook.
Review these choices on the Mac you're sharing.

- **Control** allows clicks and typing. Leave it off if the other person only needs to watch.
- **Remember** lets a device return without someone approving each visit.
- **Sound** lets a remembered device hear what the Mac plays, including calls and alerts. To listen,
  use the speaker button while connected. Each visit starts silent.
- **Unlock** lets a remembered device with control permission enter the Mac's password at its lock
  screen. Echo never saves the password. Sound and Unlock are both off until you allow them.

When the Mac locks, ordinary input, file transfers, clipboard sharing and sound stop. Unlock it at
the Mac, or use **Unlock** on a device you've allowed to do that.

## Work between Macs

| To do this | On the Mac you're using |
| --- | --- |
| See the whole display | Choose **View → Fit** |
| Inspect text at its original size | Choose **View → Actual Size** |
| Paste text into the other Mac | Take control, click where you want the text and press **⌘ V** |
| Send a file to a folder | While controlling, drag the file from Finder onto that folder in the picture |
| Choose files to send | Press **⌘ K** and choose **Send Files…** |
| Check the picture's delay | Choose **View → Show Stats** or press **⌘ I** |

## End a visit or remove access

**Disconnect** leaves the Mac. **Stop** in the shared Mac's banner ends the current visit.
Neither removes a remembered device.

To require approval again, open **Settings → Macs** on the shared Mac. Find the device under
**Allowed to open this Mac** and choose **Forget**. To stop sharing with everyone, switch off
**Share this Mac**.

[Get help](../SUPPORT.md) · [Read the privacy policy](https://echotail.net/privacy) · [Back to Echo](../README.md)
