# Dotfiles

my simple dotfiles as i'm exploring the linux ricing.

Hyprland + Qucikshell

> [!Note]
> This is in constant development so be careful

## Install

Every top-level directory is a [GNU Stow](https://www.gnu.org/software/stow/)
package that mirrors `$HOME`. Run `make` to list the commands:

```sh
make deps      # install required packages with pacman
make install   # link everything into $HOME (rerun after adding new files)
make check     # dry run, shows conflicts
make reload    # reload Hyprland and restart hyprpaper
```

## Hyprlock (Arch Linux)

```sh
sudo pacman -S --needed hyprlock
stow -t "$HOME" hypr
hyprctl reload
```

- **Win + L** locks the session; enter your Linux account password to unlock.
- **Win + M** logs out (closes the session).
- `hypr/.config/hypr/hyprlock.conf` provides a black-and-white lock screen
  matching the Quickshell bar, with a clock, date and password field.

Hyprlock is not a login manager: the login screen at boot remains GDM.

## PipeWire low latency (JACK)

```sh
sudo pacman -S --needed pipewire pipewire-jack wireplumber realtime-privileges
sudo usermod -aG realtime "$USER"
stow -t "$HOME" pipewire wireplumber
# full reboot required so systemd --user picks up the realtime group (ulimit -r -> 98)
```

- `pipewire/.config/pipewire/pipewire.conf.d/92-low-latency.conf` sets the
  default/min quantum (JACK buffer size) to 64 samples at 48 kHz (~1.33 ms).
- `realtime-privileges` grants `rtprio 98` / `memlock unlimited` to `pipewire`,
  `wireplumber` and JACK clients like Reaper so browser audio/tabs don't cause
  xruns. Avoid `rtkit` alongside it — `rtkit`'s 200 ms `RLIMIT_RTTIME` can
  `SIGKILL` Reaper on JACK activation.
- Check with `pw-top` (`QUANT` = 64, `ERR` should stay at 0) and
  `ps -eLo cls,rtprio,comm | grep -E 'pipewire|data-loop'` (`FF 88` / `FF 83`).

## Scarlett as default audio device

WirePlumber picks the default sink/source from a history of user choices
stored in `~/.local/state/wireplumber/default-nodes` (runtime state, not in
this repo). On hotplug it uses the newest entry in that history that is
connected; if none is, it falls back to the node with the highest
`priority.session` (USB ~2100 beats the onboard card ~1648).

Select the Scarlett once (on its `Direct` profile, the node names below only
exist there) and it will be used whenever it is connected, falling back to the
laptop devices when it is not:

```sh
pactl set-card-profile   alsa_card.usb-Focusrite_Scarlett_Solo_USB_Y7EHU90022ADB1-00 Direct
pactl set-default-sink   alsa_output.usb-Focusrite_Scarlett_Solo_USB_Y7EHU90022ADB1-00.Direct__Direct__sink
pactl set-default-source alsa_input.usb-Focusrite_Scarlett_Solo_USB_Y7EHU90022ADB1-00.Direct__Direct__source
```

- Node names come from `pactl list short sinks` / `pactl list short sources`
  (the serial number in the name differs on another unit).
- If auto-switching stops working, check the profile first
  (`~/.local/state/wireplumber/default-profile`): switching the Scarlett to
  `HiFi` renames its nodes, so the saved history no longer matches.
- Inspect with `wpctl status` (`*` marks the default) or `pw-metadata`.
- Reaper: Preferences → Audio → Device → Audio system: **JACK**
  (via `pipewire-jack`). Plain ALSA `hw:USB` needs exclusive access and fails
  while PipeWire holds the card. Under JACK, PipeWire auto-connects Reaper to
  the default source/sink, so a wrong default input = Reaper records the
  laptop mic. Check links with `pw-link -l` or `qpwgraph`.

## Intel onboard card buffers

```sh
stow -t "$HOME" wireplumber
systemctl --user restart wireplumber
```

- `wireplumber/.config/wireplumber/wireplumber.conf.d/51-intel-sof-latency.conf`
  gives only the onboard SOF card a 256-sample latency and 1024 headroom. With
  the global 64 quantum it xruns and can hang (`snd_pcm_avail after recover:
  Broken pipe` in `journalctl --user -u pipewire`, Spotify stutters/stops).
- `wireplumber/.config/wireplumber/wireplumber.conf.d/52-scarlett-buffers.conf`
  sets Scarlett Solo `period-size = 64`, `headroom = 64` and disables suspend
  so monitoring latency stays low without idle clicks.
- If it hangs anyway: `systemctl --user restart pipewire pipewire-pulse wireplumber`.

## Tablet mode (ThinkPad X1 Yoga)

```sh
make deps        # includes wvkbd from the AUR (on-screen keyboard)
make hyprgrass   # touchscreen gestures plugin; rerun after Hyprland updates
make install
```

- Folding the screen back (thinkpad_acpi `hotkey_tablet_mode`) turns on
  tablet mode in `quickshell/.config/quickshell/services/TabletMode.qml`: the
  panel, touchscreen and pen auto-rotate (iio-sensor-proxy), the bar grows
  and gains touch buttons (apps, window overview, keyboard, rotation lock,
  close window), and wvkbd shows up when a text field gets focus.
- Control Center tiles: **Tablet** (force tablet mode, e.g. tent mode) and
  **Auto-rotate** (rotation lock, remembered across restarts).
- Gestures (hyprgrass, `hyprland.lua`): edge swipe left/right = workspaces,
  top = Control Center, bottom = app launcher; three fingers: swipe
  sideways = workspaces, up = window overview, tap = keyboard, long-press =
  drag window.
- **Super + Tab** opens the window overview with the mouse too.
- Never guard `hl.plugin.load()` with `if not hl.plugin.hyprgrass`: Hyprland
  then loads and unloads the plugin in a loop until it crashes.

## Launcher (Quickshell)

**Super + Space** or `qs ipc call launcher toggle` (bottom edge swipe in tablet
mode). On the desktop it is a Raycast-style command palette (empty search
lists apps, recently used first); in tablet mode it goes full screen with an
app grid. Results come from the providers in
`quickshell/.config/quickshell/launcher/providers/`:

| Provider   | Prefix | Finds                                              |
|------------|--------|----------------------------------------------------|
| Apps       |        | desktop entries; desktop actions as 2nd actions    |
| Calculator | `=`    | math, units, currencies via `qalc` (`10 usd to pln`) |
| Windows    |        | open windows; Enter focuses, Shift+Enter closes    |
| System     | `>`    | lock/suspend/log out/restart/shut down, shell commands |
| WebSearch  | `?`    | fallback, always last                              |

Rank = fuzzy score (`launcher/Fuzzy.js`) × provider weight + frecency bonus
(`launcher/Usage.qml`, history in Quickshell's state dir). Up/Down, Tab or
Ctrl+N/P picks, Enter runs, Shift+Enter runs the second action, Ctrl+K or →
opens all actions of the result (press-and-hold on touch). Restart, log out
and shut down need Enter twice. New source: subclass `launcher/Provider.qml` and
list it in `launcher/Search.qml`.
