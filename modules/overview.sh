#!/usr/bin/env bash
# Module overview — Super+A workspace overview via the Hyprspace plugin (hyprpm).
# hyprexpo was dropped from hyprland-plugins in 2026, so this uses https://github.com/KZDKM/Hyprspace.
# Building needs a running Hyprland (hyprpm compiles against its headers) — run this from inside Hyprland.
#   bash modules/overview.sh install|remove [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/../lib.sh"
kwk_args "$@"; need_user
HOOK=/etc/pacman.d/hooks/kwk-hyprpm.hook
case ${1:-} in
install)
    c "Module overview (Hyprspace)"
    pac hyprpm cmake meson cpio pkgconf git gcc
    if ! in_hyprland; then
        warn "not inside Hyprland — skipping the plugin build. Log into Hyprland, then: ./install.sh --only overview"
        exit 0
    fi
    run hyprpm update || { warn "hyprpm update failed — overview left disabled"; exit 0; }
    if ! grep -q Hyprspace <<<"$(hyprpm list 2>/dev/null || true)"; then
        run hyprpm add https://github.com/KZDKM/Hyprspace || { warn "Hyprspace failed to build (likely not yet compatible with $(Hyprland --version | head -1)) — overview left disabled"; exit 0; }
    fi
    run hyprpm enable Hyprspace || { warn "could not enable Hyprspace — overview left disabled"; exit 0; }
    c "pacman hook: remind to rebuild plugins after Hyprland updates"
    if [[ ! -f $HOOK ]]; then
        run sudo mkdir -p /etc/pacman.d/hooks
        printf '%s\n' '[Trigger]' 'Operation = Upgrade' 'Type = Package' 'Target = hyprland' '' '[Action]' \
            'Description = Hyprland updated: run "hyprpm update" inside Hyprland to rebuild the overview plugin' \
            'When = PostTransaction' 'Exec = /usr/bin/true' | { [[ $DRY_RUN == 1 ]] && info "[dry-run] write $HOOK" || sudo tee "$HOOK" >/dev/null; }
    fi
    mod_lua_on overview; mod_mark overview
    run hyprpm reload -n; hypr_check ;;
remove)
    c "Removing overview"
    mod_lua_off overview; mod_unmark overview
    have hyprpm && in_hyprland && { run hyprpm disable Hyprspace || true; }
    [[ -f $HOOK ]] && run sudo rm -f "$HOOK"
    hypr_check; info "plugin sources stay in hyprpm (hyprpm remove https://github.com/KZDKM/Hyprspace to delete)" ;;
*) die "usage: $0 install|remove [--dry-run]" ;;
esac
