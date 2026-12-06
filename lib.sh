# shellcheck shell=bash
# KWK Hyprland — shared helpers. Sourced by install.sh, 0*-*.sh and modules/*.sh.
# Never run as root; sudo is used per command.

KWK_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KWK_STAMP="${KWK_STAMP:-$(date +%Y%m%d-%H%M%S)}"
KWK_BACKUP="$KWK_ROOT/backups/$KWK_STAMP"
KWK_CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
KWK_BIN="$HOME/.local/bin"
KWK_STATE="${XDG_STATE_HOME:-$HOME/.local/state}/kwk-hyprland"
KWK_WALL="$HOME/Pictures/Wallpapers/kwk-glyphs-2560x1080.png"
KWK_RICE="$HOME/Projects/kwk-rice"
export KWK_STAMP DRY_RUN="${DRY_RUN:-0}"

c()    { printf '\n\e[1;38;2;137;180;250m==> %s\e[0m\n' "$*"; }
info() { printf '    \e[38;2;166;173;200m%s\e[0m\n' "$*"; }
ok()   { printf '    \e[38;2;166;227;161m✓ %s\e[0m\n' "$*"; }
warn() { printf '    \e[38;2;250;179;135m! %s\e[0m\n' "$*" >&2; }
die()  { printf '    \e[38;2;243;139;168m✗ %s\e[0m\n' "$*" >&2; exit 1; }

# run CMD… — echo instead of executing under --dry-run
run() {
    if [[ $DRY_RUN == 1 ]]; then printf '    \e[2m[dry-run] %s\e[0m\n' "$*"; else "$@"; fi
}

# Parse the common flags every step script accepts.
kwk_args() {
    for a in "$@"; do
        case $a in
            --dry-run|-n) DRY_RUN=1 ;;
            -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d;s/^# \{0,1\}//'; exit 0 ;;
        esac
    done
}

# sudo_init — ask for the password once (needs a terminal), then keep the timestamp fresh until we exit
sudo_init() {
    [[ $DRY_RUN == 1 ]] && return 0
    if ! sudo -n true 2>/dev/null; then
        [[ -t 0 ]] || die "sudo needs a password and there's no terminal to ask in — run this from a terminal (e.g. kitty)."
        info "sudo is needed for packages, the snapper snapshot and the hyprpm plugin build"
        sudo -v || die "sudo failed"
    fi
    ( while sleep 50; do sudo -n true 2>/dev/null || exit; kill -0 "$$" 2>/dev/null || exit; done ) &
    KWK_SUDO_KEEPALIVE=$!
    trap 'kill "$KWK_SUDO_KEEPALIVE" 2>/dev/null || true' EXIT
}

need_user() { [[ $EUID -ne 0 ]] || die "Run as your normal user (sudo is used per command)."; }
have()      { command -v "$1" >/dev/null 2>&1; }

pac() {   # repo packages, idempotent
    local missing=() p
    for p in "$@"; do pacman -Qq "$p" >/dev/null 2>&1 || missing+=("$p"); done
    if ((${#missing[@]} == 0)); then ok "already installed: $*"; return; fi
    info "pacman: ${missing[*]}"
    run sudo pacman -S --needed --noconfirm "${missing[@]}"
}

aur() {   # AUR packages via yay only
    local missing=() p
    for p in "$@"; do pacman -Qq "$p" >/dev/null 2>&1 || missing+=("$p"); done
    if ((${#missing[@]} == 0)); then ok "already installed: $*"; return; fi
    have yay || die "yay is required for AUR packages (${missing[*]})."
    info "yay: ${missing[*]}"
    run yay -S --needed --noconfirm --answerdiff None --answerclean None --removemake "${missing[@]}"
}

# backup PATH — move PATH (file, dir or symlink) into this run's backup set
backup() {
    local t=$1 rel
    [[ -e $t || -L $t ]] || return 0
    rel="${t#"$HOME"/}"
    run mkdir -p "$KWK_BACKUP/$(dirname "$rel")"
    run mv "$t" "$KWK_BACKUP/$rel"
    info "backed up ~/$rel → backups/$KWK_STAMP/"
}

# link SRC DEST — symlink, backing up whatever DEST was unless it already points at SRC
link() {
    local src=$1 dst=$2
    [[ -e $src ]] || die "missing source: $src"
    if [[ -L $dst && $(readlink -f "$dst") == "$(readlink -f "$src")" ]]; then
        ok "linked ${dst/#$HOME/\~}"; return
    fi
    backup "$dst"
    run mkdir -p "$(dirname "$dst")"
    run ln -s "$src" "$dst"
    ok "linked ${dst/#$HOME/\~} → ${src#"$KWK_ROOT"/}"
}

# unlink DEST — remove DEST only if it is our symlink
unlink_ours() {
    local dst=$1
    if [[ -L $dst && $(readlink -f "$dst") == "$KWK_ROOT"/* ]]; then run rm "$dst"; ok "removed ${dst/#$HOME/\~}"; fi
}

# prune_dead DIR… — remove symlinks in DIR that point into this repo at files that no longer exist
prune_dead() {
    local d l
    for d in "$@"; do
        [[ -d $d ]] || continue
        while IFS= read -r -d '' l; do
            [[ $(readlink "$l") == "$KWK_ROOT"/* && ! -e $l ]] || continue
            run rm "$l"; info "removed stale link ${l/#$HOME/\~}"
        done < <(find "$d" -maxdepth 1 -type l -print0)
    done
}

in_hyprland() { [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] && have hyprctl; }

# Reload Hyprland if we're inside it; otherwise just verify the config offline.
hypr_check() {
    local cfg="$KWK_CFG/hypr/hyprland.lua"
    [[ -e $cfg ]] || cfg="$KWK_ROOT/config/hypr/hyprland.lua"   # not linked yet (e.g. --dry-run): check the repo copy
    if in_hyprland; then
        run hyprctl reload >/dev/null
        local errs; errs=$(hyprctl configerrors 2>/dev/null | sed '/^$/d')
        if [[ -n $errs ]]; then warn "hyprctl configerrors:"; printf '%s\n' "$errs" >&2; return 1; fi
        ok "Hyprland reloaded, no config errors"
    else
        local tmp; tmp=$(mktemp)
        if Hyprland --verify-config -c "$cfg" >"$tmp" 2>&1; then ok "config verified offline"
        else warn "Hyprland --verify-config reported problems:"; tail -20 "$tmp" >&2; rm -f "$tmp"; return 1; fi
        rm -f "$tmp"
    fi
}

# Module bookkeeping (which optional modules are installed)
mod_mark()   { run mkdir -p "$KWK_STATE/modules"; run touch "$KWK_STATE/modules/$1"; }
mod_unmark() { run rm -f "$KWK_STATE/modules/$1"; }
mod_on()     { [[ -e $KWK_STATE/modules/$1 ]]; }

# Link a module's Lua snippet into ~/.config/hypr/modules/ (loaded by hyprland.lua)
mod_lua_on()  { link "$KWK_ROOT/modules/lua/$1.lua" "$KWK_CFG/hypr/modules/$1.lua"; }
mod_lua_off() { unlink_ours "$KWK_CFG/hypr/modules/$1.lua"; }
