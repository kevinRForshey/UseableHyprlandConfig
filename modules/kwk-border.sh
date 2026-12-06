#!/usr/bin/env bash
# Module kwk-border — the active window's blue→lavender border slowly rotates (borderangle loop).
#   bash modules/kwk-border.sh install|remove [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib.sh"
kwk_args "$@"; need_user
case ${1:-} in
install) c "Module kwk-border"; mod_lua_on kwk-border; mod_mark kwk-border; hypr_check ;;
remove)  c "Removing kwk-border"; mod_lua_off kwk-border; mod_unmark kwk-border; hypr_check ;;
*) die "usage: $0 install|remove [--dry-run]" ;;
esac
