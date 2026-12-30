# Echo on Omarchy

Echo shows one computer's screen on another and lets you work on it from there. The picture is HEVC 4:4:4, so text
stays sharp, and your devices connect directly, over your local network or Tailscale: there's no Echo account to set
up. This is Echo for Omarchy. With it

- your **iPhone or iPad** opens this computer,
- your **Mac** opens this computer,
- this computer opens your **Mac**.

Echo sits in Omarchy's bar and among your apps, and shares this computer from login on. A device opens it only after
you allowed that device here, once.

- [In short](#in-short)
- [What you need](#what-you-need)
- [Install](#install)
- [Run](#run)
- [Set up](#set-up)
- [Connect](#connect)
- [While a computer is open](#while-a-computer-is-open)
- [Update and uninstall](#update-and-uninstall)
- [Where things are kept](#where-things-are-kept)
- [If something doesn't work](#if-something-doesnt-work)
- [Not there yet](#not-there-yet)

## In short

```sh
curl --proto '=https' -fsSL https://echotail.net/install.sh | sh
```

It needs Omarchy 4, on an Intel, AMD or ARM processor. Sharing this computer is in beta and also needs an NVIDIA GPU;
without one it can still open a Mac: see [What you need](#what-you-need).

1. **Install.** Run that line in a terminal on your Omarchy desktop. Nothing asks for `sudo`. When it is done, Echo's
   icon is in the bar, at the right, and with an NVIDIA GPU this computer is shared.
2. **iPhone or iPad.** Click the icon in the bar: it shows a code. Scan it with Echo on the device, then press Allow
   on this computer.
3. **Mac.** Echo on the Mac has this computer under Nearby Devices. Pair with it, check that both show the same code,
   and press Allow on this computer.
4. **From here to a Mac.** Turn on Share this Mac in Echo there. Here, open Echo from Omarchy's menu (`Super + Space`,
   Apps), press Pair beside the Mac's name, say the codes match, and allow this computer on the Mac. After that a click
   opens it.

For 2 and 3 the device has to reach this computer: with [Tailscale](#tailscale) on both, from anywhere, or on the same
network once [the firewall lets it in](#the-firewall-for-a-network-without-tailscale).

## What you need

On this computer:

| What | What for | On Omarchy 4 |
| --- | --- | --- |
| Omarchy 4 with its shell (Hyprland, Quickshell) | the bar item, the window, the settings | there |
| An NVIDIA GPU, with NVIDIA's driver 530 or later | sharing this computer: its screen is encoded on the GPU | check below |
| `wl-clipboard`, `jq`, `avahi` | copy and paste, the bar item, being found by a Mac | there |
| PipeWire, `opus` | sound, both ways | there |
| Tailscale | reaching your devices away from your own network | Omarchy menu › Install › Service › Tailscale |

To see whether the GPU can share:

```sh
ffmpeg -hide_banner -loglevel error -f lavfi -i testsrc=size=1280x720:rate=30 -frames:v 5 \
  -pix_fmt yuv444p -c:v hevc_nvenc -f null - && echo "This GPU can share."
```

It encodes five test frames the way Echo does and keeps nothing. If it ends in an error, this computer can't be
shared, but it can still open a Mac. Without NVIDIA's driver the installer leaves sharing off and says so.

On the other device:

- **Mac**: Echo for Mac, on macOS 26 or later with Apple silicon, from [echotail.net](https://echotail.net).
- **iPhone or iPad**: Echo for iPhone and iPad.

Echo's apps open only a computer whose Echo works with theirs. If the Mac or the iPhone says that one of the two
needs an update, that is what differs: update Echo there, or [here](#update-and-uninstall).

Sharing was tried on Omarchy 4.6 with Hyprland 0.57 and an NVIDIA GPU. Opening a Mac was tried there, and on Omarchy 4
for ARM in a virtual machine without an NVIDIA GPU.

## Install

```sh
curl --proto '=https' -fsSL https://echotail.net/install.sh | sh
```

Your other devices see this computer under its hostname. To choose another name, which can't hold `"`, `\`, `%` or `$`,
or start with `-`:

```sh
curl --proto '=https' -fsSL https://echotail.net/install.sh | sh -s -- --name "Studio"
```

Run it in a terminal on the desktop, not over SSH: the installer talks to Omarchy's shell. It

1. downloads Echo, ready to run, and checks that the download is the one we published,
2. puts the program in `~/.local/bin/echo-linux`,
3. with an NVIDIA GPU, starts `echo-host.service`, which shares this computer from every login on,
4. puts Echo's icon in the bar, at the right,
5. puts Echo among your apps, with its window and its settings.

Everything it installs goes under your home folder, and the installer never asks for `sudo`. At the end it says what
is shared and how this computer is reached. To build Echo yourself instead, see
[the program's own page](../linux/README.md#install-what-you-built).

## Run

There is nothing to start. After the install, and after every login:

- **This computer is shared** by `echo-host.service`, a service of your own user that starts with the desktop.
- **Echo's icon is in the bar.** Click it for its panel: the code an iPhone or iPad scans, who is connected, the
  switch that shares this computer, your computers with a button to open each, and at the bottom Open Echo, Pair
  iPhone or iPad…, Settings… and Quit Echo. Quit Echo also stops sharing, and it stays off, after a login too, until
  you turn Share this computer on again.
- **Echo is among your apps.** Open Omarchy's menu with `Super + Space` and choose Echo under Apps. Its window lists
  your computers, pairs with a new one and opens it.

The same from a terminal:

```sh
echo-app                 # Echo's window
echo-app --code          # the window, with the code an iPhone or iPad scans
echo-app --pair          # the window, on the page that pairs another computer
echo-app --settings      # Echo's settings
echo-app --quit          # closes it, with the computer it has open

echo-linux host state    # what is shared, who is connected, the devices allowed, where this computer is reached
echo-linux host code     # the code to scan, in the terminal, until Ctrl-C
echo-linux host allow 3  # lets in the device that is asking, by the number host state gives it (deny refuses it)
echo-linux host stop     # ends the device's session, and keeps it out for about 3 minutes
echo-linux host mute     # stops the sound a device hears of this computer, until it asks again
echo-linux host hear <key> on      # lets a device hear this computer, by the key host state lists (off: no longer)
echo-linux host unlock <key> on    # lets it unlock this computer, the same way
echo-linux host off      # stops sharing this computer (on shares it again, at every login)
echo-linux list          # the computers this one can open
```

To open the bar's panel with a key, bind one to `omarchy-shell shell toggle insanearts.echo ''`.

## Set up

### This computer's name

The name is the installer's `--name`. To change it, run the installer again with the new one:

```sh
curl --proto '=https' -fsSL https://echotail.net/install.sh | sh -s -- --name "Office"
```

That restarts sharing, so a device connected at that moment is cut off. The devices you allowed stay allowed. An
update keeps the name; `--name "$(cat /etc/hostname)"` goes back to the hostname.

### Tailscale

Tailscale puts your devices on a network of their own, wherever they are. With it on this computer and on the other
device, both signed in to the same tailnet, Echo works from anywhere and nothing has to be opened in the firewall.

On Omarchy: menu › Install › Service › Tailscale. On the iPhone, iPad or Mac: the Tailscale app, switched on.

### The firewall, for a network without Tailscale

A device reaches this computer on UDP port 7678, and no other port can be chosen. Omarchy's firewall lets that in
over Tailscale and not from your local network. For devices on the same Wi-Fi or cable that don't use Tailscale:

```sh
sudo ufw allow 7678/udp
```

Or only on one network interface (`ip -br addr` lists them):

```sh
sudo ufw allow in on <interface> to any port 7678 proto udp
```

### Sharing on and off

The switch is Share this computer: in the bar's panel, in the list at the left of Echo's window, and in Echo's
settings. Off, no device can open this computer, and it stays off over a login until you turn it on again.

### Who may open this computer

Echo's settings (the gear in its window, or `echo-app --settings`) list the devices you allowed, under Devices. Each
can be taken out there (Don't Let It Open This Computer…): it then has to ask again and be allowed here. General has
Status Color: the colour Echo shows in the bar while a device is connected.

### Let a device hear this computer

Each device is allowed it on its own, and none is at first: in Echo's settings, under Devices, click the ⋯ on the
device's card and turn on Sound. That can't be done while a device is connected, so press Stop first. A banner says so
when a device asks to hear this computer and may not. Turn it off in the same place, also while the device is connected.

From then on the speaker button in Echo on that device plays all that this computer plays, other apps, alerts and calls
too, and never what the microphone hears. Every connection starts silent. This computer's own speakers go on as they
were: turned down or muted, the device still hears it. While a device hears this computer, Echo's panel in the bar says
so and has Stop Sound. When this computer locks, its sound stops.

If your bar has Omarchy's microphone, it shows it in use meanwhile: it takes any recording for one of the microphone.

### Unlock this computer from a device

Each device is allowed it on its own, and none is at first: in Echo's settings, under Devices, click the ⋯ on the
device's card and turn on Unlock. That can't be done while a device is connected, so press Stop first. Turn it off in
the same place, also while the device is connected.

From then on, when this computer is locked and that device has it open, the device asks for this computer's password.
Echo types it at the lock screen, as the keyboard here would, and doesn't keep it. A wrong one counts like one typed
here: after ten in a row Omarchy takes no password for two minutes.

Any device can lock this computer: with System › Lock in Omarchy's menu, or with `⌃⌘L`, which is `Super + Ctrl + L`
here.

## Connect

Every pairing is done once, and is approved by the person at the computer that is shared. Echo never allows a device
by itself. Allowing a device means it sees and controls this computer, now and whenever it connects. It can then do
anything you can do here, and that includes changing Echo's own settings with a command, so allow only a device you
trust.

### iPhone or iPad → this computer

1. Click Echo's icon in the bar. With no device allowed yet, the panel opens on a code. Later it is under Pair iPhone
   or iPad… in the same panel.
2. In Echo on the iPhone or iPad, choose Scan Code, or Add a Device where it already has one, and scan the code.
3. A card comes at the top of this computer's screen, naming the device. Press Allow.

The picture is on the device a moment later. From then on the device opens this computer without asking.

The device has to be able to reach this computer: Tailscale switched on on both, or the same network with
[the firewall opened](#the-firewall-for-a-network-without-tailscale). A new code comes every half minute, and each
is good for a minute. No code is shown while a device is connected or asking.

Can't scan? Click Can't scan? under the code: it shows the name to type on the device. There, press Type Its Name
Instead under the camera.

### Mac → this computer

1. Have Tailscale on both, or both on the same network with
   [the firewall opened](#the-firewall-for-a-network-without-tailscale).
2. On the Mac, open Echo and choose Pair…. This computer is under Nearby Devices, by its name. Click Look Again if it
   isn't there yet.
3. Pair with it. The Mac shows a six-digit code, and a card at the top of this computer's screen shows one too.
4. If the two codes are the same, press Allow in the card.

After that the Mac opens this computer with a click and without a code. With Tailscale on both, it also does so from
another network.

### This computer → Mac

1. On the Mac, open Echo and turn on Share this Mac, in the list at the left or in its menu.
2. On this computer, open Echo (`Super + Space`, Apps, Echo). The window lists the computers that share, found on
   your tailnet and on this network. Click Look Again if the Mac isn't there yet.
3. Press Pair beside the Mac's name. Both computers show a code.
4. If the codes are the same, click They Match here, then Allow on the Mac.

After that a click opens the Mac: from Echo's window, or from Open beside it in the bar's panel.

## While a computer is open

The Mac's screen is in a window with a bar over the picture: the list of computers, the Mac's name and what you are
doing there, its displays where it has several, Watch and Control, Fit and 100%, the numbers of the link, full
screen, and Disconnect.

- **It opens in Watch.** Nothing you type or click goes to the Mac.
- **Control** sends your keys and clicks there. Click Control, or tap `Right Ctrl`. A ring round the picture shows
  it, and a line says "Your keys and clicks go to" the Mac.
- **`Right Ctrl`, tapped again, gives the keyboard back** to Omarchy. On a keyboard without that key:
  `Ctrl + Alt + Shift + G`.
- **`Super` is the Mac's Command.** `Super + C` copies there, `Super + Space` opens Spotlight, `Super + Tab` goes
  through its apps. While you control, these go to the Mac and not to Omarchy. `Ctrl + Alt + Shift + K` makes `Alt`
  the Mac's Command instead.
- **The speaker** at the picture's upper right plays what the Mac plays, and stops it. Every visit starts silent. Sound
  stops too when the picture does, or when the Mac doesn't answer for a moment: press the speaker again to go on. The
  person at the Mac is asked the first time, and can change it there in Echo's settings, under Devices.
- **Copy and paste** crosses. `Super + V` pastes on the Mac what you copied last, here or there: text, files, folders
  or a picture. Text you copy on the Mac is on this computer's clipboard when you give the keyboard back or close the
  window. Files and pictures copied there come when you give the keyboard back or go to another window, by themselves
  up to 32 MB; for more, the window asks first. Copy something here meanwhile and it stays on the clipboard: the files
  open in their folder instead. Closing the window stops what is still coming. Two things stay here:
  what a password manager marks as a password, and more than 256 KB of text or a picture of more than 64 MB. The first
  `Super + V` after copying one pastes nothing, and the window says why; the next pastes what the Mac holds.
- **Dropping files.** Drag files or folders from this computer's file manager onto the picture and let go: they land on
  what is there, as if dropped on the Mac itself. Where that doesn't take them, the Mac shows them in Finder. Another
  Omarchy computer does the same, and saves what nothing takes in `Downloads/Echo`. While you only watch, letting go
  takes control first.
- **Dragging files out.** While you control, drag files or folders out of the picture and let go of them on a program
  here, such as the file manager, which waits while they come over. Some programs give up after a second, and the window
  says so: for a large file, use the file manager. Let go where nothing takes them, or press Cancel, and nothing stays
  here.
- **Files on their way there** show in the picture's corner, with how far they are and Cancel. They go on, and are still
  pasted, while you use another window. Giving the keyboard back, swapping the Command key or watching again stops what
  was pasted, and what was dropped but hasn't begun to go. Closing the window stops all of them.
- **One computer is open at a time.** Another one chosen from the list is asked about first.

An iPhone, iPad or Mac that has this computer open works the other way round: its Echo shows this computer's screen,
and its keys, clicks, typing and pasted text arrive here. The bar's icon shows that a device is connected, and its
panel has a Stop button that ends the session. After Stop, that device can connect again in about 3 minutes. While a
device is connected, this computer's display stays on and it doesn't lock itself. You can still lock it.

An iPhone or iPad can also send files and photos. They are saved in the folder Echo in your Downloads, also from a device
set to Place where I'm working, and a banner says which arrived. A name that is taken gets a number, as `report 2.pdf`.
There is no switch for this: any device you allowed can send files here.

Files can be dropped on this computer's picture on a Mac or iPad. The program they are let go on takes them as from a
hand here: the file manager copies them into its folder. Where nothing takes them, or something else was clicked or
moved there while they arrived, they are saved in Echo in your Downloads too.

Files dragged out of a window here can be let go on that Mac, or on an Omarchy computer that has this one open.

Files and pictures copied on that device can be pasted here too, as text is: `⌘V` there puts them on this computer's
clipboard and pastes them, in the file manager for one. Files and pictures copied here can be brought to that device
the same way, as text is. A password manager's copy never is. A picture goes only if it is copied as PNG. When the
connection drops on the way, the device goes on where it was once it is back, within about 2 minutes.

On the device that has it open, `⌘` is this computer's `Super`, so `⌘F` fills the screen as `Super + F` does. With a
letter none of Omarchy's shortcuts use, `⌘` is `Ctrl`, so `⌘Z` undoes. In a terminal it stays `Super`, as `Ctrl + Z`
would stop the program there. Text copied on this computer goes to the device, but not what a password manager marks
as a password.

The speaker button on that device plays what this computer plays, once you
[let it hear this computer](#let-a-device-hear-this-computer). While this computer is locked, no file, no copy and no
sound crosses, and the device can type only the password, once you
[let it unlock this computer](#unlock-this-computer-from-a-device).

## Update and uninstall

To update, run the same line again:

```sh
curl --proto '=https' -fsSL https://echotail.net/install.sh | sh
```

A device connected at that moment is cut off, and can connect again right after. This computer keeps its name, the
devices allowed and the computers paired, and sharing stays off if you turned it off. Echo doesn't look for updates by
itself on Omarchy yet: each version is on [Echo's releases page](https://github.com/theiskaa/echo/releases).

To take Echo out:

```sh
~/.local/lib/echo-linux/uninstall.sh             # the bar item, the window, the service and the program
~/.local/lib/echo-linux/uninstall.sh --forget    # and the key, the devices allowed, the computers paired, the files pasted, the settings
```

Without `--forget`, a later install finds the same devices allowed and the same computers paired.

If you [opened the firewall](#the-firewall-for-a-network-without-tailscale), close it again with the same command and
`delete` after `ufw`: `sudo ufw delete allow 7678/udp`.

## Where things are kept

| Path | What |
| --- | --- |
| `~/.local/bin/echo-linux` | the program: it shares this computer and opens another |
| `~/.local/bin/echo-app` | what opens Echo's window and settings |
| `~/.local/lib/echo-linux/` | the window's files, `uninstall.sh`, and the licences of what Echo is built with |
| `~/.config/systemd/user/echo-host.service` | the service that shares this computer |
| `~/.config/omarchy/plugins/insanearts.echo/` | the bar item |
| `~/.local/share/applications/echo-linux.desktop` | Echo among your apps |
| `~/.local/share/echo/` | this computer's key, the devices allowed, the computers paired, and files pasted or dropped here for a week, the newest and up to 10 GB of them |
| `~/.config/echo-linux/settings.json` | what Echo's settings keep |
| `~/Downloads/Echo/` | files from other devices, in your Downloads folder wherever that is |

## If something doesn't work

**The installer stops.** It says why. "Run this command in a terminal on your Omarchy desktop" means it was run away
from the desktop, over SSH for one.

**The panel says "Sharing couldn't start".** Look at what the service says:

```sh
systemctl --user status echo-host.service
journalctl --user -u echo-host.service -e
```

The usual cause is another copy of Echo already holding UDP port 7678, such as one started by hand with
`echo-linux share`.

**A device connects and gets no picture.** The same two commands say why. "The GPU's HEVC 4:4:4 encoder couldn't
start" means the GPU or its driver can't encode the screen (see [What you need](#what-you-need)): the encoder is
first asked for when a device opens this computer, so pairing works and the picture doesn't.

**The iPhone scanned the code and nothing came.** The device doesn't reach this computer. Switch Tailscale on on
both, or put both on the same network and [open the firewall](#the-firewall-for-a-network-without-tailscale).
`echo-linux host state` says at which names and addresses this computer is reached.

**No card to allow a device.** `echo-linux host state` says who is asking and the command that lets it in.

**The Mac doesn't list this computer.** Check that sharing is on here (`echo-linux host state`), and that Tailscale is
on on both, or both are on the same network with
[the firewall opened](#the-firewall-for-a-network-without-tailscale) and Avahi runs
(`systemctl is-active avahi-daemon`). Then click Look Again on the Mac.

**Echo's window doesn't list the Mac, or says it isn't answering.** On the Mac, Echo has to be open with Share this Mac
on, and the Mac awake. The two need Tailscale on both, or the same network.

**My keys act on Omarchy and not on the Mac.** The window is in Watch: click Control or tap `Right Ctrl`.

**Echo's window is a tile.** It should float in the middle of the screen. Hyprland forgets that when its settings are
reloaded. Close Echo and open it again.

**A device says that this computer doesn't allow sound.** Sound isn't on for that device yet, or this computer is
locked. Disconnect the device, then turn it on: see
[Let a device hear this computer](#let-a-device-hear-this-computer).

**A device I allowed shouldn't open this computer any more.** Echo's settings › Devices › that device › Don't Let It
Open This Computer…

## Not there yet

- Sharing needs an NVIDIA GPU, and is in beta: it was tried on few computers so far. Opening a Mac doesn't need one.
- On ARM processors Echo was tried only in a virtual machine so far.
- A device that hears this computer also hears the Mac that is open here, while that one's sound is on.
- A picture pasted as HEIC, as an iPhone's photos are, isn't taken. PNG and JPEG are. Sent as a file, any picture is.
- A password with a character none of this computer's keyboard layouts has can't be typed from a device.
- A key held on an iPhone or iPad acts as many presses here. Only Shift, Control, Alt and `⌘` are held.
- This computer's name is set by the installer. Its settings show it and can't change it.
- The window and the panel have a dark look only.
- What a device types or clicks here while the link stalls for more than a second is dropped, and has to be done
  again.
- The first-run introduction of the Mac app isn't here.
