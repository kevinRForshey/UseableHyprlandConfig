#!/usr/bin/env bash
# Step 04 — toolkit theming for Hyprland only: Qt (qt6ct + Kvantum Catppuccin Mocha Blue), cursor, asset checks.
# GTK apps already follow the GNOME settings (KWK rice) through xdg-desktop-portal-gtk, so GNOME's dconf is
# deliberately left alone — don't press "Apply" in nwg-look unless you want GNOME changed too.
#   bash 04-theme.sh [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib.sh"
kwk_args "$@"; need_user

seed() {   # seed FILE <<content — write only if FILE doesn't exist (these apps rewrite their configs)
    local f=$1 body; body=$(command cat)
    if [[ -e $f ]]; then ok "keeping existing ${f/#$HOME/\~}"; return; fi
    run mkdir -p "$(dirname "$f")"
    if [[ $DRY_RUN == 1 ]]; then info "[dry-run] write ${f/#$HOME/\~}"; else printf '%s\n' "$body" >"$f"; fi
    ok "wrote ${f/#$HOME/\~}"
}

c "Qt: qt6ct + Kvantum (Catppuccin Mocha Blue)"
seed "$KWK_CFG/Kvantum/kvantum.kvconfig" <<'K'
[General]
theme=catppuccin-mocha-blue
K
seed "$KWK_CFG/qt6ct/qt6ct.conf" <<'Q'
[Appearance]
style=kvantum
icon_theme=Papirus-Dark
standard_dialogs=xdgdesktopportal
custom_palette=false

[Fonts]
fixed="JetBrainsMono Nerd Font Mono,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
general="JetBrainsMono Nerd Font Propo,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
Q
[[ -d /usr/share/Kvantum/catppuccin-mocha-blue ]] && ok "Kvantum theme installed" \
    || warn "Kvantum theme 'catppuccin-mocha-blue' not found — check kvantum-theme-catppuccin-git (step 02)."

c "Cursor"
if [[ -d /usr/share/icons/catppuccin-mocha-blue-cursors ]]; then ok "catppuccin-mocha-blue-cursors (size 32, set in env.lua)"
else warn "cursor theme missing — install catppuccin-cursors-mocha (step 02)."; fi

c "KWK assets"
[[ -f $KWK_WALL ]] && ok "wallpaper ${KWK_WALL/#$HOME/\~}" \
    || warn "no kwk-glyphs wallpaper — generate with: python3 $KWK_RICE/wallpapers/mkwalls.py"
[[ -f $KWK_RICE/kwk-avatar.png ]] && ok "lock-screen avatar" || warn "missing $KWK_RICE/kwk-avatar.png (hyprlock shows no avatar)"

c "Theme colour files"
run "$KWK_ROOT/bin/kwk-hypr-theme"
in_hyprland && { run pkill -SIGUSR2 waybar 2>/dev/null || true; run swaync-client -rs 2>/dev/null || true; }
ok "theme applied"
