#!/usr/bin/env bash
# Module alt-tab — Alt+Tab / Alt+Shift+Tab window switcher (rofi window mode, icons, both displays).
#   bash modules/alt-tab.sh install|remove [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib.sh"
kwk_args "$@"; need_user
case ${1:-} in
install) c "Module alt-tab"; mod_lua_on alt-tab; mod_mark alt-tab; hypr_check ;;
remove)  c "Removing alt-tab"; mod_lua_off alt-tab; mod_unmark alt-tab; hypr_check ;;
*) die "usage: $0 install|remove [--dry-run]" ;;
esac
