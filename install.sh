#!/usr/bin/env bash
# Installs this niri + Noctalia setup into your home folder.
#
#   ./install.sh              install (asks for your weather location)
#   ./install.sh --dry-run    only show what would be done
#   ./install.sh --system     also install the parts that need root (sudo):
#                             the Super-tap launcher service
#   --lat 6.93 --lon 79.85    weather location without asking
#   --monitor DP-1            your main monitor (found automatically when niri runs)
#   --no-terminal             skip foot / fish / fastfetch
#   --no-widgets              don't clone the desktop widgets
#   NO_APPLY=1 ./install.sh   don't touch the running session (for testing)
#
# Every file it replaces is copied to ~/.local/share/niri-dotfiles/backup-<time>/
# first. Run it again any time; it only changes what differs.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
DRY=0; SYSTEM=0; TERMINAL=1; WIDGETS=1; LAT=""; LON=""; MONITOR=""
while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY=1 ;;
        --system) SYSTEM=1 ;;
        --no-terminal) TERMINAL=0 ;;
        --no-widgets) WIDGETS=0 ;;
        --lat) LAT=$2; shift ;;
        --lon) LON=$2; shift ;;
        --monitor) MONITOR=$2; shift ;;
        -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 1 ;;
    esac
    shift
done
[ "$(id -u)" = 0 ] && { echo "Run this as your normal user, not root (it asks for sudo when needed)." >&2; exit 1; }

BACKUP="$HOME/.local/share/niri-dotfiles/backup-$(date +%Y%m%d-%H%M%S)"
say() { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
note() { printf '    %s\n' "$*"; }
run() { if [ "$DRY" = 1 ]; then note "[dry-run] $*"; else "$@"; fi; }

# ---------- packages ----------
say "Checking packages"
need=(niri noctalia foot fish fastfetch jq librsvg python-pillow xwayland-satellite
      xdg-desktop-portal-gnome xdg-desktop-portal-gtk wireplumber brightnessctl grim
      ttf-jetbrains-mono-nerd ttf-material-symbols-variable papirus-icon-theme
      power-profiles-daemon git)
aur=(quickshell-git qtengine darkly-bin ttf-rubik-vf)
[ "$SYSTEM" = 1 ] && need+=(python-evdev)
missing=(); missing_aur=()
for p in "${need[@]}"; do pacman -Qq "$p" &>/dev/null || missing+=("$p"); done
for p in "${aur[@]}"; do
    # quickshell may come as quickshell or quickshell-git
    [ "$p" = quickshell-git ] && { pacman -Qq quickshell-git &>/dev/null || pacman -Qq quickshell &>/dev/null || missing_aur+=("$p"); continue; }
    pacman -Qq "$p" &>/dev/null || missing_aur+=("$p")
done
if [ ${#missing[@]} -gt 0 ] || [ ${#missing_aur[@]} -gt 0 ]; then
    [ ${#missing[@]} -gt 0 ] && note "missing:      sudo pacman -S ${missing[*]}"
    [ ${#missing_aur[@]} -gt 0 ] && note "missing (AUR): paru -S ${missing_aur[*]}"
    note "Install them, then run this again (or carry on; those parts won't work yet)."
    if [ "$DRY" = 0 ]; then read -rp "    Carry on anyway? [y/N] " a; [ "${a,,}" = y ] || exit 1; fi
else
    note "all there"
fi

# ---------- values to fill in ----------
if [ -z "$MONITOR" ] && command -v niri >/dev/null && niri msg -j outputs &>/dev/null; then
    MONITOR=$(niri msg -j outputs | python3 -c 'import json,sys; d=json.load(sys.stdin); print(next(iter(d)) if d else "")')
fi
if [ -z "$MONITOR" ]; then
    for s in /sys/class/drm/card*-*/status; do
        [ "$(cat "$s")" = connected ] && { MONITOR=$(basename "$(dirname "$s")" | sed 's/^card[0-9]*-//'); break; }
    done
fi
MONITOR=${MONITOR:-DP-1}
if [ -z "$LAT" ] || [ -z "$LON" ]; then
    if [ "$DRY" = 1 ]; then LAT=${LAT:-0}; LON=${LON:-0}
    else
        note "Weather location (decimal degrees; look yours up on a map). Empty = 0,0, change later in Noctalia."
        read -rp "    latitude:  " LAT; read -rp "    longitude: " LON
        LAT=${LAT:-0}; LON=${LON:-0}
    fi
fi
NVIDIA=0   # an Nvidia display controller (PCI vendor 10de, class 03xx)?
for d in /sys/bus/pci/devices/*; do
    [ "$(cat "$d/vendor" 2>/dev/null)" = 0x10de ] && case "$(cat "$d/class" 2>/dev/null)" in 0x03*) NVIDIA=1 ;; esac
done
say "Main monitor: $MONITOR   location: $LAT,$LON   Nvidia GPU: $([ $NVIDIA = 1 ] && echo yes || echo no)"

# ---------- copying ----------
# put SRC DST [MODE]: fill in {{HOME}} {{USER}} {{MONITOR}} {{LAT}} {{LON}},
# back up DST if it differs, then write it.
put() {
    local src="$HERE/$1" dst="$2" mode="${3:-644}" tmp
    tmp=$(mktemp)
    sed -e "s|{{HOME}}|$HOME|g" -e "s|{{USER}}|$USER|g" -e "s|{{MONITOR}}|$MONITOR|g" \
        -e "s|{{LAT}}|$LAT|g" -e "s|{{LON}}|$LON|g" "$src" > "$tmp"
    if [ "$1" = config/niri/config.kdl ] && [ "$NVIDIA" = 0 ]; then
        sed -i -E 's/^(\s*)(LIBVA_DRIVER_NAME|__GLX_VENDOR_LIBRARY_NAME|NVD_BACKEND) /\1\/\/ \2 /' "$tmp"
    fi
    if [ -e "$dst" ] && cmp -s "$tmp" "$dst"; then rm -f "$tmp"; return; fi
    if [ -e "$dst" ]; then
        run mkdir -p "$BACKUP/$(dirname "${dst#$HOME/}")"
        run cp -a "$dst" "$BACKUP/${dst#$HOME/}"
    fi
    note "$dst"
    if [ "$DRY" = 1 ]; then rm -f "$tmp"; return; fi
    mkdir -p "$(dirname "$dst")"
    install -m "$mode" "$tmp" "$dst"
    rm -f "$tmp"
}

say "niri"
put config/niri/config.kdl "$HOME/.config/niri/config.kdl"
[ -e "$HOME/.config/niri/lone-window.kdl" ] || put config/niri/lone-window.kdl "$HOME/.config/niri/lone-window.kdl"
[ -e "$HOME/.config/niri/noctalia.kdl" ] || put config/niri/noctalia.kdl "$HOME/.config/niri/noctalia.kdl"
# focus-ring gradient: Noctalia rewrites it from the template on every colour change;
# this first copy only has to exist so config.kdl's include works before that.
[ -e "$HOME/.config/niri/noctalia-gradient.kdl" ] || put config/niri/noctalia-gradient.kdl "$HOME/.config/niri/noctalia-gradient.kdl"

say "Noctalia"
put state/noctalia/settings.toml "$HOME/.local/state/noctalia/settings.toml"
put config/noctalia-plugins/catalog.toml "$HOME/.config/noctalia-plugins/catalog.toml"
put config/noctalia/templates/niri-gradient.kdl "$HOME/.config/noctalia/templates/niri-gradient.kdl"
for f in "$HERE"/config/noctalia-plugins/gpu-watts/*; do
    put "config/noctalia-plugins/gpu-watts/$(basename "$f")" "$HOME/.config/noctalia-plugins/gpu-watts/$(basename "$f")"
done
put config/qtengine/config-niri.json "$HOME/.config/qtengine/config-niri.json"
put config/quickshell/bar-clock/shell.qml "$HOME/.config/quickshell/bar-clock/shell.qml"

say "Helper scripts (~/.local/bin)"
for f in "$HERE"/bin/*; do put "bin/$(basename "$f")" "$HOME/.local/bin/$(basename "$f")" 755; done

if [ "$TERMINAL" = 1 ]; then
    say "Terminal (foot, fish greeting, fastfetch)"
    put config/foot/foot.ini "$HOME/.config/foot/foot.ini"
    put config/fish/functions/fish_greeting.fish "$HOME/.config/fish/functions/fish_greeting.fish"
    put config/fastfetch/niri.jsonc "$HOME/.config/fastfetch/niri.jsonc"
    put config/fastfetch/arch-niri.txt "$HOME/.config/fastfetch/arch-niri.txt"
fi

if pacman -Qq plasma-browser-integration &>/dev/null; then
    say "Firefox media keys (Plasma browser integration only inside Plasma)"
    put config/firefox/org.kde.plasma.browser_integration.json \
        "$HOME/.mozilla/native-messaging-hosts/org.kde.plasma.browser_integration.json"
fi

if [ "$WIDGETS" = 1 ]; then
    say "Desktop widgets + buddy"
    if [ -d "$HOME/.config/quickshell/desk-widgets/.git" ]; then
        note "already there: update with  git -C ~/.config/quickshell/desk-widgets pull"
    elif [ -e "$HOME/.config/quickshell/desk-widgets" ]; then
        note "~/.config/quickshell/desk-widgets exists but is not a git clone: left alone"
    else
        run git clone -q https://github.com/chamalkalakshan/desk-widgets-niri "$HOME/.config/quickshell/desk-widgets"
    fi
fi

run mkdir -p "$HOME/.local/state/desk-widgets" "$HOME/Pictures/Wallpapers"
[ -e "$HOME/.local/state/desk-widgets/lock-state" ] || { [ "$DRY" = 1 ] || echo unlocked > "$HOME/.local/state/desk-widgets/lock-state"; }

if [ "$SYSTEM" = 1 ]; then
    say "System parts (sudo)"
    tmp=$(mktemp); sed "s|{{USER}}|$USER|g" "$HERE/system/super-tap-launcher" > "$tmp"
    run sudo install -m 755 "$tmp" /usr/local/bin/super-tap-launcher; rm -f "$tmp"
    run sudo install -m 644 "$HERE/system/super-tap-launcher.service" /etc/systemd/system/super-tap-launcher.service
    run sudo systemctl daemon-reload
    run sudo systemctl enable --now super-tap-launcher.service
fi

# ---------- apply now if the session is running ----------
if [ "$DRY" = 0 ] && [ -z "${NO_APPLY:-}" ] && niri msg version &>/dev/null; then
    say "Applying to the running niri session"
    niri msg action load-config-file >/dev/null 2>&1 || true
    if noctalia msg config-get shell.animation.speed &>/dev/null; then
        "$HOME/.local/bin/noctalia-qt-colors" || true
        "$HOME/.local/bin/noctalia-lock-tiles" >/dev/null 2>&1 || true
        "$HOME/.local/bin/noctalia-lock-weather" >/dev/null 2>&1 || true
        [ -f "$HOME/.face" ] && { "$HOME/.local/bin/noctalia-lock-avatar" || true; }
    fi
    note "Log out and back in to start the keepers, widgets and clock."
fi

say "Done."
[ -d "$BACKUP" ] && note "Replaced files were saved in $BACKUP"
exit 0
