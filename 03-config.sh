#!/usr/bin/env bash
# Step 03 — link the KWK configs into ~/.config and helpers into ~/.local/bin (backing up whatever was there),
# then verify the Hyprland config (reload + configerrors inside Hyprland, --verify-config outside).
#   bash 03-config.sh [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib.sh"
kwk_args "$@"; need_user

c "Regenerating theme files from theme/palette.toml"
run "$KWK_ROOT/bin/kwk-hypr-theme"

c "Pruning stale links from earlier runs"
prune_dead "$KWK_CFG/hypr" "$KWK_CFG/hypr/modules" "$KWK_BIN"

c "Hyprland config → ~/.config/hypr/"
# The old hyprlang config would be ambiguous next to hyprland.lua: move it into the backup set.
backup "$KWK_CFG/hypr/hyprland.conf"
for f in "$KWK_ROOT"/config/hypr/*.lua "$KWK_ROOT"/config/hypr/*.conf; do
    link "$f" "$KWK_CFG/hypr/$(basename "$f")"
done
run mkdir -p "$KWK_CFG/hypr/modules"
[[ -e $KWK_CFG/hypr/local.lua ]] || info "personal overrides go in ~/.config/hypr/local.lua (optional, never touched)"

c "Shell components → ~/.config/{waybar,rofi,swaync,wlogout}"
for d in waybar rofi swaync wlogout; do link "$KWK_ROOT/config/$d" "$KWK_CFG/$d"; done

c "Waypaper (seeded once — it rewrites its own config)"
if [[ -e $KWK_CFG/waypaper/config.ini ]]; then ok "keeping existing ~/.config/waypaper/config.ini"
else run mkdir -p "$KWK_CFG/waypaper"; run cp "$KWK_ROOT/config/waypaper/config.ini" "$KWK_CFG/waypaper/config.ini"; ok "seeded"; fi

c "Helpers → ~/.local/bin"
for b in kwk-keys kwk-snap kwk-hypr-rescue kwk-hypr-theme; do link "$KWK_ROOT/bin/$b" "$KWK_BIN/$b"; done

c "Verifying Hyprland config"
hypr_check || die "fix the errors above (configs are linked; backups in backups/$KWK_STAMP/)"
in_hyprland && run pkill -SIGUSR2 waybar 2>/dev/null || true
