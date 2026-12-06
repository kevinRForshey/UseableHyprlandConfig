#!/usr/bin/env bash
# Module dev-layout — Super+D: pick a ~/Projects folder, open editor (WS1), terminal (WS2), browser (WS6).
#   bash modules/dev-layout.sh install|remove [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib.sh"
kwk_args "$@"; need_user
case ${1:-} in
install) c "Module dev-layout"; link "$KWK_ROOT/bin/kwk-dev" "$KWK_BIN/kwk-dev"; mod_lua_on dev-layout; mod_mark dev-layout; hypr_check ;;
remove)  c "Removing dev-layout"; mod_lua_off dev-layout; unlink_ours "$KWK_BIN/kwk-dev"; mod_unmark dev-layout; hypr_check ;;
*) die "usage: $0 install|remove [--dry-run]" ;;
esac
