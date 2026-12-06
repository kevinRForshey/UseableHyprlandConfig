#!/usr/bin/env bash
# Module widgets — the kwk-rice desktop widgets (clock, typed C# line, now playing, system card) on Display 2,
# drawn on the background layer by bin/kwk-desk (gtk4-layer-shell). The GNOME azclock version is untouched.
#   bash modules/widgets.sh install|remove [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib.sh"
kwk_args "$@"; need_user
case ${1:-} in
install)
    c "Module widgets"
    pac gtk4-layer-shell python-gobject
    [[ -x $KWK_RICE/widgets/kwk-widget-stats ]] || warn "missing $KWK_RICE/widgets/kwk-widget-stats — the system card will say so"
    link "$KWK_ROOT/bin/kwk-desk" "$KWK_BIN/kwk-desk"
    mod_lua_on widgets; mod_mark widgets; hypr_check
    if in_hyprland && ! pgrep -f 'bin/kwk-desk' >/dev/null; then run hyprctl dispatch 'hl.dsp.exec_cmd("uwsm app -- kwk-desk")' >/dev/null; fi ;;
remove)
    c "Removing widgets"
    run pkill -f "$KWK_BIN/kwk-desk" || run pkill -f 'bin/kwk-desk' || true
    mod_lua_off widgets; unlink_ours "$KWK_BIN/kwk-desk"; mod_unmark widgets; hypr_check ;;
*) die "usage: $0 install|remove [--dry-run]" ;;
esac
