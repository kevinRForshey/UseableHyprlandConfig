#!/usr/bin/env bash
# KWK Hyprland installer — Hyprland + a complete Kode-With-Kevin desktop, next to GNOME.
#
#   ./install.sh --all                 steps 00–04 + the default modules
#   ./install.sh --only 03             one step (00 01 02 03 04) or module name (dock, overview …)
#   ./install.sh --choose              gum checklist of steps and modules
#   ./install.sh --remove <module>     uninstall one optional module
#   ./install.sh --list                show steps/modules and what's installed
#   add --dry-run (-n) to any of the above to print commands without changing anything
#
# GNOME is never modified. Pick "Hyprland (uwsm-managed)" at GDM to use it.
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib.sh"
need_user

STEPS=(00-preflight 01-hyprland 02-components 03-config 04-theme)
MODULES=(alt-tab overview dock waybar-dev dev-layout widgets kwk-border focus-mode)
DEFAULT_MODULES=("${MODULES[@]}")   # all selected in the spec

mode=""; target=""
while (($#)); do
    case $1 in
        --all) mode=all ;;
        --only) mode=only; target=${2:?--only needs a step or module}; shift ;;
        --remove) mode=remove; target=${2:?--remove needs a module}; shift ;;
        --choose) mode=choose ;;
        --list) mode=list ;;
        --dry-run|-n) DRY_RUN=1 ;;
        -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d;s/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown option: $1 (see --help)" ;;
    esac
    shift
done
export DRY_RUN KWK_STAMP
[[ -n $mode ]] || { sed -n '2,/^set -euo/p' "$0" | sed '$d;s/^# \{0,1\}//'; exit 1; }

flags=(); [[ $DRY_RUN == 1 ]] && flags+=(--dry-run)

# one installer at a time (a second copy would race on backups/ and symlinks)
if [[ $mode != list ]]; then
    exec 9>"${XDG_RUNTIME_DIR:-/tmp}/kwk-hyprland-install.lock"
    flock -n 9 || die "another ./install.sh is already running"
fi
[[ $mode == list ]] || sudo_init

run_step() {
    local s=$1 f
    f=$(compgen -G "$KWK_ROOT/${s}*.sh" | head -1 || true)
    [[ -n $f ]] || die "no such step: $s"
    bash "$f" "${flags[@]}"
}
failed=()
run_module() {   # a broken module must not stop the others; summarised at the end, safe to re-run
    [[ -f $KWK_ROOT/modules/$1.sh ]] || die "no such module: $1"
    bash "$KWK_ROOT/modules/$1.sh" install "${flags[@]}" || { warn "module $1 failed"; failed+=("$1"); }
}

case $mode in
    list)
        printf 'Steps:   %s\n' "${STEPS[*]}"
        for m in "${MODULES[@]}"; do printf '  module %-12s %s\n' "$m" "$(mod_on "$m" && echo installed || echo -)"; done ;;
    all)
        for s in "${STEPS[@]}"; do run_step "$s"; done
        for m in "${DEFAULT_MODULES[@]}"; do run_module "$m"; done ;;
    only)
        if [[ " ${MODULES[*]} " == *" $target "* ]]; then run_module "$target"; else run_step "$target"; fi ;;
    remove)
        [[ " ${MODULES[*]} " == *" $target "* ]] || die "not a module: $target"
        bash "$KWK_ROOT/modules/$target.sh" remove "${flags[@]}" ;;
    choose)
        have gum || { c "Installing gum for the picker"; pac gum; }
        mapfile -t picked < <(gum choose --no-limit --height 20 \
            --header "Space = toggle, Enter = run (in order)" \
            --selected "$(IFS=,; echo "${STEPS[*]},${DEFAULT_MODULES[*]}")" \
            "${STEPS[@]}" "${MODULES[@]}")
        ((${#picked[@]})) || { info "nothing selected"; exit 0; }
        for p in "${picked[@]}"; do
            if [[ " ${MODULES[*]} " == *" $p "* ]]; then run_module "$p"; else run_step "$p"; fi
        done ;;
esac

if ((${#failed[@]})); then
    c "Finished with problems"
    warn "failed modules: ${failed[*]} — fix the error above and re-run: ./install.sh --only <module>"
    exit 1
fi
if [[ $mode != list ]]; then
    c "Done"
    [[ $DRY_RUN == 1 ]] && info "dry run — nothing was changed."
    in_hyprland || info "Log out, pick \"Hyprland (uwsm-managed)\" at GDM. Super+/ shows every shortcut."
fi
