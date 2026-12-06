#!/usr/bin/env bash
# Module focus-mode — Super+Shift+G toggles kwk-focus (animations/blur/shadows/gaps off, DND, dock hidden) + Waybar indicator.
#   bash modules/focus-mode.sh install|remove [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib.sh"
kwk_args "$@"; need_user
case ${1:-} in
install) c "Module focus-mode"; link "$KWK_ROOT/bin/kwk-focus" "$KWK_BIN/kwk-focus"; mod_lua_on focus-mode; mod_mark focus-mode; hypr_check
         in_hyprland && run pkill -SIGUSR2 waybar || true ;;
remove)  c "Removing focus-mode"; [[ -e ${XDG_RUNTIME_DIR:-/tmp}/kwk-hypr-focus ]] && have kwk-focus && run kwk-focus off
         mod_lua_off focus-mode; unlink_ours "$KWK_BIN/kwk-focus"; mod_unmark focus-mode; hypr_check
         in_hyprland && run pkill -SIGUSR2 waybar || true ;;
*) die "usage: $0 install|remove [--dry-run]" ;;
esac
