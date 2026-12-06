#!/usr/bin/env bash
# Step 02 — desktop components: launcher, bar, wallpaper, notifications, lock/idle, clipboard,
# screenshots, OSD, power menu, tray applets, file manager, theming tools, fonts, cursor.
#   bash 02-components.sh [--dry-run]
#
# Nothing here is enabled as a systemd user service: units like waybar.service / hypridle.service hang
# off graphical-session.target, which GNOME also reaches. They're started from autostart.lua instead,
# so they only ever run inside Hyprland.
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib.sh"
kwk_args "$@"; need_user

c "Installing components (repo)"
pac rofi waybar awww swaync hyprlock hypridle cliphist wl-clipboard \
    grim slurp satty swayosd network-manager-applet blueman nautilus \
    nwg-look qt6ct kvantum papirus-icon-theme ttf-jetbrains-mono-nerd pavucontrol

c "Installing components (AUR)"
aur waypaper wlogout kvantum-theme-catppuccin-git catppuccin-cursors-mocha

c "Checking that no component autostarts in GNOME"
for u in waybar.service hypridle.service hyprpolkitagent.service swaync.service swayosd.service; do
    if [[ $(systemctl --user is-enabled "$u" 2>/dev/null) == enabled ]]; then
        warn "$u is enabled and will also run under GNOME — consider: systemctl --user disable $u"
    fi
done
ok "components installed"
