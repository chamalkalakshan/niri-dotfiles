# niri-dotfiles

My [niri](https://github.com/YaLTeR/niri) desktop on Arch / CachyOS, with the
[Noctalia](https://github.com/noctalia-dev/noctalia) shell: a compact top bar, wallpaper-matched
colours everywhere, glass desktop widgets with a little buddy, a tile lock screen, and a terminal with
a gradient Arch logo. An install script puts it all in place and backs up whatever it replaces.

![niri desktop with the Noctalia bar, widget cards, the buddy and the clock](docs/desktop.png)

| | |
|---|---|
| ![Tile lock screen](docs/lockscreen.png) | ![foot with the gradient Arch logo and fastfetch](docs/terminal.png) |

*Desktop, lock screen and terminal. The town name is blurred.*

## What's in it

**niri** (`config/niri/config.kdl`)
- Default niri key bindings, plus a few for Noctalia (below); Super+Q has a short cooldown so a
  double press doesn't close two windows.
- A window alone on a workspace opens floating and centred at a comfortable size, and tiles again
  when a second window joins (`niri-lone-window-float`).
- Gaps 8, half-width columns, bouncy workspace switch, no spinning window animations,
  `prefer-no-csd`, dark Qt apps through qtengine with Noctalia's colours.

**Noctalia** (`state/noctalia/settings.toml`, `config/noctalia-plugins/`)
- Bar centre: weather, date, 12-hour time and media as floating see-through capsules; a fixed-width
  window-title pill fed by `niri-bar-title`.
- Glass panels, faster animations, colours follow the wallpaper (niri + foot templates).
- Pushing the mouse to the top-middle screen edge opens the control centre (plugin
  `chamalka/gpu-watts`, which also draws the lock-screen system tiles cheaply).
- Idle: lock, screen off, suspend at 10 / 15 / 30 minutes.

**Lock screen**
- A centred tile cluster: big clock, date, a random funny greeting after each unlock
  (`noctalia-lock-greeting`), weather tile (`noctalia-lock-weather`), GPU watts / CPU / RAM / network
  tiles, round profile picture from your `~/.face` (`noctalia-lock-avatar`). Idles at desktop power.

**Desktop**
- Glass widget cards and the buddy: [desk-widgets-niri](https://github.com/chamalkalakshan/desk-widgets-niri)
  (cloned by the installer). The buddy on its own: [desk-buddy](https://github.com/chamalkalakshan/desk-buddy).
- A calm desktop clock (`config/quickshell/bar-clock`).
- Helpers run under `niri-keep`, which starts them again if they crash; Noctalia under
  `noctalia-keeper`, which also puts the lock screen back if it dies while locked.

**Terminal** (`config/foot`, `config/fish`, `config/fastfetch`)
- foot with Noctalia's colours, slightly see-through and blurred.
- fish greeting: the official Arch logo in a wallpaper-coloured gradient (a real image via sixel)
  next to a fastfetch panel.

**System parts** (only with `--system`)
- Tap Super on its own to open the launcher (`super-tap-launcher`, a small root service that only
  listens to key presses; niri has no tap bindings).
- Firefox's media keys work outside Plasma: Plasma's browser connector only starts inside Plasma.

## Keys added to niri's defaults

| Keys | Action |
|---|---|
| Super (tap) / Super+D | launcher |
| Super+S | control centre |
| Super+V | clipboard history |
| Super+Alt+V | float / tile the window |
| Super+Alt+W | wallpaper picker |
| Super+Alt+P | power menu |
| Super+L | lock |
| Super+T / Super+E / Super+W | foot / Dolphin / Firefox |
| Super+Q | close window (ignores a second press within 0.3 s) |

## Requirements

Arch-based system with:

- `niri noctalia foot fish fastfetch jq librsvg python-pillow xwayland-satellite
  xdg-desktop-portal-gnome xdg-desktop-portal-gtk wireplumber brightnessctl grim
  ttf-jetbrains-mono-nerd ttf-material-symbols-variable papirus-icon-theme power-profiles-daemon git`
- From the AUR: `quickshell-git qtengine darkly-bin ttf-rubik-vf`
- For `--system`: `python-evdev`
- Nvidia only: the three Nvidia variables in `config.kdl` are switched off automatically on other GPUs.

The installer checks all of these and lists what's missing.

## Install

```sh
git clone https://github.com/chamalkalakshan/niri-dotfiles
cd niri-dotfiles
./install.sh --dry-run      # see what it would do
./install.sh                # asks for your weather location
./install.sh --system       # also the Super-tap service (sudo)
```

Then log out and choose the niri session. Options: `--lat` / `--lon` (no question), `--monitor NAME`
(found automatically when niri is running), `--no-terminal`, `--no-widgets`.

It fills in your home folder, user name, main monitor and location, and copies every file it would
replace to `~/.local/share/niri-dotfiles/backup-<time>/`. To undo, copy those files back.

## After installing

- **Monitor:** the output block in `~/.config/niri/config.kdl` has no mode, so niri picks one. Add
  your mode there if needed, e.g. `mode "3440x1440@100.000"`.
- **Lock screen layout** was made on a 3440×1440 screen. Rearrange it with
  `noctalia msg lockscreen-widgets-edit` (and `-exit`) if it doesn't fit yours.
- **Wallpapers** go in `~/Pictures/Wallpapers`; pick one with Super+Alt+W.
- **Profile picture:** put a square picture at `~/.face`, then run `noctalia-lock-avatar`.

## Files

| Path | Goes to |
|---|---|
| `config/niri/` | `~/.config/niri/` |
| `state/noctalia/settings.toml` | `~/.local/state/noctalia/settings.toml` |
| `config/noctalia-plugins/` | `~/.config/noctalia-plugins/` |
| `config/quickshell/bar-clock/` | `~/.config/quickshell/bar-clock/` |
| `config/qtengine/config-niri.json` | `~/.config/qtengine/` |
| `config/foot/`, `config/fish/`, `config/fastfetch/` | `~/.config/…` |
| `config/firefox/…json` | `~/.mozilla/native-messaging-hosts/` |
| `bin/` | `~/.local/bin/` |
| `system/` | `/usr/local/bin/` and `/etc/systemd/system/` (`--system`) |

Placeholders `{{HOME}}`, `{{USER}}`, `{{MONITOR}}`, `{{LAT}}`, `{{LON}}` are filled in by `install.sh`.
