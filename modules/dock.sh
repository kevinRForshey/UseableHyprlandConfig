#!/usr/bin/env bash
# Module dock — nwg-dock-hyprland on Display 1 (DP-3): bottom, autohide, icon 52, KWK pill style.
#   bash modules/dock.sh install|remove [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib.sh"
kwk_args "$@"; need_user
PIN="${XDG_CACHE_HOME:-$HOME/.cache}/nwg-dock-pinned"
case ${1:-} in
install)
    c "Module dock"
    pac nwg-dock-hyprland
    link "$KWK_ROOT/config/nwg-dock-hyprland/kwk.css" "$KWK_CFG/nwg-dock-hyprland/kwk.css"
    link "$KWK_ROOT/bin/kwk-dock" "$KWK_BIN/kwk-dock"
    if [[ ! -s $PIN ]]; then
        rider=$(basename -s .desktop "$(ls "$HOME"/.local/share/applications/jetbrains-rider*.desktop 2>/dev/null | head -1)" 2>/dev/null || true)
        info "pinning kitty, brave, nautilus${rider:+, rider}"
        [[ $DRY_RUN == 1 ]] || printf '%s\n' kitty brave-browser org.gnome.Nautilus ${rider:+"$rider"} >"$PIN"
    else ok "keeping existing pinned apps ($PIN)"; fi
    mod_lua_on dock; mod_mark dock; hypr_check
    if in_hyprland && ! pgrep -f '(^|/)nwg-dock-hyprland( |$)' >/dev/null; then run setsid -f kwk-dock >/dev/null 2>&1; fi ;;
remove)
    c "Removing dock"
    run pkill -f '(^|/)nwg-dock-hyprland( |$)' || true
    mod_lua_off dock; unlink_ours "$KWK_CFG/nwg-dock-hyprland/kwk.css"; unlink_ours "$KWK_BIN/kwk-dock"; mod_unmark dock
    hypr_check; info "package nwg-dock-hyprland left installed" ;;
*) die "usage: $0 install|remove [--dry-run]" ;;
esac
