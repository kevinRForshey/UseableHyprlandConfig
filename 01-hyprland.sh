#!/usr/bin/env bash
# Step 01 — Hyprland core: compositor, uwsm session, portals, polkit agent, audio, helpers.
#   bash 01-hyprland.sh [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib.sh"
kwk_args "$@"; need_user

c "Installing Hyprland core"
pac hyprland uwsm xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
    hyprpolkitagent hyprland-guiutils qt5-wayland qt6-wayland
c "Installing audio + desktop helpers"
pac pipewire wireplumber pipewire-pulse playerctl brightnessctl jq gum libnotify pacman-contrib

c "Checking the GDM session entry"
if [[ -f /usr/share/wayland-sessions/hyprland-uwsm.desktop ]]; then ok "\"Hyprland (uwsm-managed)\" will be listed at GDM"
else warn "hyprland-uwsm.desktop missing — GDM may only show plain \"Hyprland\" (also works)."; fi

ok "Hyprland $(Hyprland --version 2>/dev/null | head -1 | awk '{print $2}') installed"
