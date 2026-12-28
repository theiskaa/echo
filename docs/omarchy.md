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
git clone https://github.com/theiskaa/echo.git
cd echo
linux/omarchy/install.sh
```

It needs Omarchy 4, Rust and `wayland-protocols` to build with, and an NVIDIA GPU to share this computer: see
[What you need](#what-you-need).

1. **Install.** Run the three lines in a terminal on your Omarchy desktop. Echo is built there, which takes a while
   the first time, and nothing asks for `sudo`. When it is done, Echo's icon is in the bar, at the right, and this
   computer is shared.
2. **iPhone or iPad.** Click the icon in the bar: it shows a code. Scan it with Echo on the device, then press Allow
   on this computer.
3. **Mac.** With both on the same network the first time, Echo on the Mac has this computer under Nearby Macs. Pair
   with it, check that both show the same code, and press Allow on this computer.
4. **From here to a Mac.** Open Echo from Omarchy's menu (`Super + Space`, Apps), press Pair on the Mac, say the
   codes match, and allow this computer on the Mac. After that a click opens it.

Away from home, [Tailscale](#tailscale) on both devices is what lets them reach each other.

## What you need

On this computer:

| What | What for | On Omarchy 4 |
| --- | --- | --- |
| Omarchy 4 with its shell (Hyprland, Quickshell) | the bar item, the window, the settings | there |
| An NVIDIA GPU with `hevc_nvenc` in FFmpeg | sharing this computer: its screen is encoded on the GPU | check below |
| `ffmpeg`, `wl-clipboard`, `jq`, `avahi` | picture, copy and paste, the bar item, being found by a Mac | there |
| `wayland-protocols` | has to be there when Echo is built, or Super shortcuts won't reach the Mac you control | `sudo pacman -S --needed wayland-protocols` |
| Rust (`cargo`) | building Echo | Omarchy menu › Install › Development › Rust |
| Tailscale | reaching your devices away from your own network | Omarchy menu › Install › Service › Tailscale |

To see whether the GPU can share:

```sh
ffmpeg -hide_banner -loglevel error -f lavfi -i testsrc=size=1280x720:rate=30 -frames:v 5 \
  -pix_fmt yuv444p -c:v hevc_nvenc -f null - && echo "This GPU can share."
```

It encodes five test frames the way Echo does and keeps nothing. If it ends in an error, this computer can't be
shared. Opening a Mac from it doesn't need that encoder, though it was tried only with an NVIDIA GPU so far.

On the other device:

- **Mac**: Echo for Mac, on macOS 26 or later with Apple silicon, from [echotail.net](https://echotail.net).
- **iPhone or iPad**: Echo for iPhone and iPad.

Echo's apps open only a computer whose Echo works with theirs. If the Mac or the iPhone says that one of the two
needs an update, that is what differs: update Echo there, or `git pull` and install again here.

Tried on Omarchy 4.6 with Hyprland 0.57 and an NVIDIA GPU.

## Install

First what Omarchy doesn't bring by itself: Rust, from Omarchy's menu (Install › Development › Rust), and

```sh
sudo pacman -S --needed wayland-protocols
```

Then Echo:

```sh
git clone https://github.com/theiskaa/echo.git
cd echo
linux/omarchy/install.sh --name "Studio"
```

`--name` is what your other devices call this computer. Without it, that is the hostname. A name can't hold `"`,
`\`, `%` or `$`.

Run it in a terminal on the desktop, not over SSH: the installer talks to Omarchy's shell. It

1. builds the program (`cargo build --release`),
2. puts it in `~/.local/bin/echo-linux`,
3. starts `echo-host.service`, which shares this computer from every login on,
4. puts Echo's icon in the bar, at the right,
5. puts Echo among your apps, with its window and its settings.

Everything it installs goes under your home folder, and the installer never asks for `sudo`. At the end it says what
is shared and how this computer is reached.

| Command | What it does |
| --- | --- |
| `linux/omarchy/install.sh [--name NAME]` | Everything. A device connected at that moment is cut off. |
| `linux/omarchy/install.sh --program` | Only the program. Nothing that runs is stopped. |
| `linux/omarchy/install.sh --app` | Only the window and the bar item. |
| `linux/omarchy/install.sh --bar` | Only the bar item. |
| `linux/omarchy/uninstall.sh [--forget]` | Takes Echo out. See [Update and uninstall](#update-and-uninstall). |

## Run

There is nothing to start. After the install, and after every login:

- **This computer is shared** by `echo-host.service`, a service of your own user that starts with the desktop.
- **Echo's icon is in the bar.** Click it for its panel: the code an iPhone or iPad scans, who is connected, the
  switch that shares this computer, your computers with a button to open each, and at the bottom Open Echo, Pair
  iPhone or iPad…, Settings… and Quit Echo.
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
echo-linux host allow    # lets in the device that is asking (deny refuses it)
echo-linux host stop     # ends the device's session, and keeps it out for about 3 minutes
echo-linux host off      # stops sharing this computer (on shares it again, at every login)
echo-linux list          # the computers this one can open
```

To open the bar's panel with a key, bind one to `omarchy-shell shell toggle insanearts.echo ''`.

## Set up

### This computer's name

The name is the installer's `--name`. To change it, run the installer again with the new one:

```sh
linux/omarchy/install.sh --name "Office"
```

That restarts sharing, so a device connected at that moment is cut off. The devices you allowed stay allowed. Run
without `--name`, the installer goes back to the hostname.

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

## Connect

Every pairing is done once, and is approved by the person at the computer that is shared. Echo never allows a device
by itself. Allowing a device means it sees and controls this computer, now and whenever it connects.

Echo's apps were made for Macs, so they call this computer a Mac: it is found under Add a Mac and Nearby Macs.

### iPhone or iPad → this computer

1. Click Echo's icon in the bar. With no device allowed yet, the panel opens on a code. Later it is under Pair iPhone
   or iPad… in the same panel.
2. In Echo on the iPhone or iPad, add a computer (Add a Mac) and scan the code.
3. A card comes at the top of this computer's screen, naming the device. Press Allow.

The picture is on the device a moment later. From then on the device opens this computer without asking.

The device has to be able to reach this computer: Tailscale switched on on both, or the same network with
[the firewall opened](#the-firewall-for-a-network-without-tailscale). A new code comes every half minute, and each
is good for a minute. No code is shown while a device is connected or asking.

Can't scan? Click Can't scan? under the code: it shows the name to type on the device, under Add a Mac › Somewhere
else. On the iPhone we tried, that field was offered only while Echo's list was empty: with a Mac already in the
list, adding a computer went straight to the scan.

### Mac → this computer

1. The first time, have the Mac on the same local network as this computer. That is how the Mac finds it.
2. On the Mac, open Echo and choose Pair a Mac. This computer is under Nearby Macs, by its name. Click Look Again if
   it isn't there yet.
3. Pair with it. The Mac shows a six-digit code, and a card at the top of this computer's screen shows one too.
4. If the two codes are the same, press Allow in the card.

After that the Mac opens this computer with a click and without a code. With Tailscale on both, it also does so from
another network.

### This computer → Mac

1. On the Mac, open Echo and turn on Share this Mac.
2. On this computer, open Echo (`Super + Space`, Apps, Echo). The window lists the computers that share, found on
   your tailnet and on this network. Click Look Again if the Mac isn't there yet.
3. Press Pair on the Mac. Both computers show a code.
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
- **Copy and paste** of text crosses. `Super + V` pastes on the Mac what this computer's clipboard holds, but not what
  a password manager marks as a password. What you copy on the Mac is on this computer's clipboard when you give the
  keyboard back.
- **One computer is open at a time.** Another one chosen from the list is asked about first.

An iPhone, iPad or Mac that has this computer open works the other way round: its Echo shows this computer's screen,
and its keys, clicks, typing and pasted text arrive here. The bar's icon shows that a device is connected, and its
panel has a Stop button that ends the session. After Stop, that device can connect again in about 3 minutes. While a
device is connected, this computer's display stays on and it doesn't lock itself. You can still lock it.

On that device, `⌘` is this computer's `Super`, so `⌘F` fills the screen as `Super + F` does. With a letter none of
Omarchy's shortcuts use, `⌘` is `Ctrl`, so `⌘Z` undoes. In a terminal it stays `Super`, as `Ctrl + Z` would stop the
program there. Text copied on this computer goes to the device, but not what a password manager marks as a password.

## Update and uninstall

To update without cutting anyone off:

```sh
git pull
linux/omarchy/install.sh --program    # the new program; what runs now keeps the old one
linux/omarchy/install.sh --app        # the new window and bar item
systemctl --user restart echo-host.service    # sharing takes the new program; a connected device is cut off
```

Or everything at once, which cuts off a connected device. Give the name again, or it goes back to the hostname:

```sh
git pull
linux/omarchy/install.sh --name "Studio"
```

`--program` keeps the program it replaced in `~/.local/lib/echo-linux/previous/`, to go back to.

To take Echo out:

```sh
linux/omarchy/uninstall.sh             # the bar item, the window, the service and the program
linux/omarchy/uninstall.sh --forget    # and this computer's key, the devices allowed, the Macs paired, the settings
```

Without `--forget`, a later install finds the same devices allowed and the same Macs paired.

## Where things are kept

| Path | What |
| --- | --- |
| `~/.local/bin/echo-linux` | the program: it shares this computer and opens another |
| `~/.local/bin/echo-app` | what opens Echo's window and settings |
| `~/.local/lib/echo-linux/` | the window's files, and the program before the last `--program` |
| `~/.config/systemd/user/echo-host.service` | the service that shares this computer |
| `~/.config/omarchy/plugins/insanearts.echo/` | the bar item |
| `~/.local/share/applications/echo-linux.desktop` | Echo among your apps |
| `~/.local/share/echo/` | this computer's key, the devices allowed, the computers paired |
| `~/.config/echo-linux/settings.json` | what Echo's settings keep |

## If something doesn't work

**The installer stops.** It says what is missing: install that and run it again. "cargo is needed" straight after
installing Rust goes away in a new terminal. "The Omarchy shell isn't answering" means it was run away from the
desktop, over SSH for one.

**The panel says "Sharing couldn't start".** Look at what the service says:

```sh
systemctl --user status echo-host.service
journalctl --user -u echo-host.service -e
```

The usual cause is another copy of Echo already holding UDP port 7678, such as one started by hand with
`echo-linux share`.

**A device connects and gets no picture.** The same two commands say why. "The GPU's HEVC 4:4:4 encoder couldn't
start" means the GPU has no `hevc_nvenc` (see [What you need](#what-you-need)): the encoder is first asked for when a
device opens this computer, so pairing works and the picture doesn't.

**The iPhone scanned the code and nothing came.** The device doesn't reach this computer. Switch Tailscale on on
both, or put both on the same network and [open the firewall](#the-firewall-for-a-network-without-tailscale).
`echo-linux host state` says at which names and addresses this computer is reached.

**No card to allow a device.** `echo-linux host state` says who is asking, and `echo-linux host allow` lets it in.

**The Mac doesn't list this computer.** The first time, the two have to be on the same local network. Check that
sharing is on here (`echo-linux host state`) and that Avahi runs (`systemctl is-active avahi-daemon`), then click
Look Again on the Mac.

**Echo's window doesn't list the Mac, or says it is offline.** On the Mac, Echo has to be open with Share this Mac
on, and the Mac awake. The two need Tailscale on both, or the same network.

**My keys act on Omarchy and not on the Mac.** The window is in Watch: click Control or tap `Right Ctrl`. If only the
Super shortcuts stay here, Echo was built without `wayland-protocols`. Install it, then make the build take it in:

```sh
sudo pacman -S --needed wayland-protocols
touch linux/csrc/wayland_inhibit.c
linux/omarchy/install.sh --program
```

The Mac you open after that has the shortcuts.

**Echo's window is a tile.** It should float in the middle of the screen. Hyprland forgets that when its settings are
reloaded. Close Echo and open it again.

**A device I allowed shouldn't open this computer any more.** Echo's settings › Devices › that device › Don't Let It
Open This Computer…

## Not there yet

- Sharing needs an NVIDIA GPU. Opening a Mac doesn't, but was tried only with one so far.
- No sound and no files.
- A locked computer can't be unlocked from a device. The device says that it is locked, and nothing typed or clicked
  there arrives until somebody unlocks it here.
- This computer's name is set by the installer. Its settings show it and can't change it.
- The window and the panel have a dark look only.
- What a device types or clicks here while the link stalls for more than a second is dropped, and has to be done
  again.
- The first-run introduction of the Mac app isn't here.
