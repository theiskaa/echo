# Echo for Omarchy: the app

What puts Echo on an Omarchy desktop: its place in the bar, its window and settings, and the service that shares this
computer from login on. The program itself is the crate in [`..`](..).

**How to install it, run it, set it up and connect a device is in [the guide](../../docs/omarchy.md).**

```sh
./install.sh --name "Studio"    # everything; NAME is what your other devices call this computer
./install.sh --program          # only the program; nothing that runs is stopped
./install.sh --app              # only the window and the bar item
./install.sh --bar              # only the bar item
./uninstall.sh                  # takes Echo out; --forget also drops the key, the devices and the settings
```

Run them in a terminal on the desktop. Nothing asks for `sudo`, and everything goes under your home folder. The full
install restarts sharing, which cuts off a device that is connected at that moment.

| Here | What it is | Where it is installed |
| --- | --- | --- |
| `install.sh`, `uninstall.sh` | puts everything in place, takes it out | |
| `echo-host.service` | shares this computer from login on (`echo-linux share`) | `~/.config/systemd/user/` |
| `plugin/` | the bar item and its panel: the code to scan, who is connected, your computers | `~/.config/omarchy/plugins/insanearts.echo/` |
| `app/` | Echo's window and its settings | `~/.local/lib/echo-linux/app/` |
| `echo-app` | opens the window (`--code`, `--pair`, `--settings`, `--open <key>`, `--quit`) | `~/.local/bin/echo-app` |
| `icons/` | Echo's icon, for the app entry | `~/.local/share/icons/hicolor/` |

The parts the bar and the window have in common are files in `plugin/` and links in `app/`.
