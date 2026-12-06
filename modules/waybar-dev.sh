#!/usr/bin/env bash
# Module waybar-dev — extra Waybar items: Claude plan usage, Docker container count (click → lazydocker), weather.
# The items already exist in config/waybar/config.jsonc and stay hidden until this module links their helpers.
#   bash modules/waybar-dev.sh install|remove [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib.sh"
kwk_args "$@"; need_user
case ${1:-} in
install)
    c "Module waybar-dev"
    pac lazydocker
    link "$KWK_ROOT/bin/kwk-claude-quota" "$KWK_BIN/kwk-claude-quota"
    link "$KWK_ROOT/bin/kwk-docker-count" "$KWK_BIN/kwk-docker-count"
    link "$KWK_ROOT/bin/kwk-weather" "$KWK_BIN/kwk-weather"
    [[ -f $HOME/.claude/.credentials.json ]] || warn "no ~/.claude/.credentials.json — Claude usage stays hidden until you log in to Claude Code"
    mod_mark waybar-dev
    in_hyprland && run pkill -SIGUSR2 waybar || true ;;
remove)
    c "Removing waybar-dev"
    unlink_ours "$KWK_BIN/kwk-claude-quota"; unlink_ours "$KWK_BIN/kwk-docker-count"; unlink_ours "$KWK_BIN/kwk-weather"; mod_unmark waybar-dev
    in_hyprland && run pkill -SIGUSR2 waybar || true ;;
*) die "usage: $0 install|remove [--dry-run]" ;;
esac
