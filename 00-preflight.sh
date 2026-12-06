#!/usr/bin/env bash
# Step 00 — preflight: sanity checks, NVIDIA KMS, snapper safety snapshot. Changes nothing else.
#   bash 00-preflight.sh [--dry-run]
set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib.sh"
kwk_args "$@"; need_user

# read-only sudo checks: never prompt during --dry-run
SUDO=(sudo); [[ $DRY_RUN == 1 ]] && SUDO=(sudo -n)

c "Preflight checks"
[[ -f /etc/arch-release ]] || die "Arch-based system required."
ok "Arch-based: $(. /etc/os-release; echo "$PRETTY_NAME")"
have yay && ok "yay present" || die "yay not found (needed for AUR packages)."
have sudo || die "sudo not found."
[[ -d $KWK_RICE ]] && ok "kwk-rice assets at ${KWK_RICE/#$HOME/\~}" \
    || warn "kwk-rice not found at $KWK_RICE — avatar/logo/widgets fall back to defaults."
if [[ -f $KWK_WALL ]]; then ok "wallpaper ${KWK_WALL/#$HOME/\~}"
else warn "missing $KWK_WALL — run kwk-rice/wallpapers/mkwalls.py, or pick one later with Super+W."; fi

c "Checking session manager (GDM) and GNOME (left untouched)"
systemctl is-enabled gdm.service >/dev/null 2>&1 && ok "GDM enabled" \
    || warn "GDM not enabled — you'll need another way to start the uwsm session."

c "Checking NVIDIA kernel modesetting"
if grep -qi 'vga.*nvidia\|3d.*nvidia' <<<"$(lspci 2>/dev/null || true)"; then
    ms=$(command cat /sys/module/nvidia_drm/parameters/modeset 2>/dev/null || "${SUDO[@]}" cat /sys/module/nvidia_drm/parameters/modeset 2>/dev/null || echo "?")
    if [[ $ms == Y ]]; then ok "nvidia_drm modeset=Y"
    else
        warn "nvidia_drm modeset is '$ms' — Hyprland needs it on."
        conf=/etc/modprobe.d/nvidia-kwk.conf
        if [[ -f $conf ]]; then warn "$conf already written — reboot to apply it"
        elif [[ $DRY_RUN == 1 || ! -t 0 ]]; then info "would offer to write $conf + mkinitcpio -P (needs an interactive, non-dry run)"
        else
            read -rp "    Write '$conf' (modeset=1 fbdev=1) and rebuild initramfs? [y/N] " a
            if [[ ${a,,} == y ]]; then
                echo 'options nvidia_drm modeset=1 fbdev=1' | sudo tee "$conf" >/dev/null
                sudo mkinitcpio -P && ok "done — reboot before starting Hyprland"
            else warn "skipped; set it yourself before using Hyprland"; fi
        fi
    fi
else info "no NVIDIA GPU detected — NVIDIA env vars in env.lua are harmless"; fi

c "Safety snapshot (snapper 'pre-KWK-hyprland')"
if have snapper && [[ -e /etc/snapper/configs/root ]]; then
    # one snapshot per config, ever — re-runs reuse it (each config checked on its own)
    for cfg in root home; do
        [[ -e /etc/snapper/configs/$cfg ]] || continue
        if grep -q 'pre-KWK-hyprland' <<<"$("${SUDO[@]}" snapper -c "$cfg" list --columns description 2>/dev/null || true)"; then
            ok "$cfg: snapshot already exists"
        else
            run sudo snapper -c "$cfg" create -d "pre-KWK-hyprland" -c number -u important=yes
            ok "$cfg: snapshot created (roll back with btrfs-assistant)"
        fi
    done
elif [[ $DRY_RUN == 1 ]] && have snapper; then info "[dry-run] would create snapper snapshot pre-KWK-hyprland (needs sudo to check)"
else warn "snapper not configured — continuing without a snapshot (configs are still backed up)."; fi

ok "preflight passed"
