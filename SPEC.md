# KWK Hyprland — Install & Configuration Spec

**Status:** v5 implemented (re-run hardening, Super+Ctrl+Space, bouncy animations + glow, Waybar Tile/Float + CAPS pills) · 2026-12-03
**Quick reference for Claude Code:** `CLAUDE.md` · **Printable overview:** `docs/KWK-Hyprland-Overview.pdf` (`python3 docs/mkoverview.py`)
**Goal:** One rerunnable script set that installs Hyprland on an Arch-based system and configures it into a complete, daily-driver desktop styled with the **Kode With Kevin (KWK)** rice: Catppuccin Mocha, blue accent, JetBrains Mono Nerd Font 14pt.

---

## 0. Target system (detected on this machine)

| Item | Value | Spec impact |
|---|---|---|
| Distro | EndeavourOS (Arch), `yay` available | pacman for repo pkgs, `yay` for AUR only |
| Kernel | `linux-lts` 6.18 (+ `linux`) | — |
| GPU | NVIDIA RTX 5060 (Blackwell), `nvidia-open` 620.x, `egl-wayland`, `libva-nvidia-driver` | NVIDIA env vars + modeset check (§1.3) |
| Hyprland | **0.57.2 already installed** — config is now **Lua** (`hyprland.lua`) | Old `~/.config/hypr/hyprland.conf` (hyprlang, deprecated `blur = yes` / `drop_shadow`) gets backed up and replaced |
| Already installed | `waybar`, `wofi`, `kitty` | Waybar kept; wofi replaced by rofi |
| Display manager | GDM (KWK-themed) | Keep GDM; Hyprland appears as a session next to GNOME |
| Monitors | **Display 1:** `DP-3` 2560×1080@60, x=0 (primary) · **Display 2:** `DP-2` 2560×1080@60, x=2560 | Hard-coded layout, overridable in `monitors.lua` |
| Default browser | Brave (`brave-browser.desktop`) | `Ctrl+B` / launcher uses `xdg-open`-resolved default |
| Shell / term | zsh + starship, kitty | Reused as-is from kwk-rice dotfiles |
| Safety net | snapper + snap-pac (from kwk-rice `01-install.sh`) | Snapshot before install |

**Non-goal:** touching the GNOME setup. GNOME stays fully usable; you choose the session at the GDM login screen.

---

## 1. Step 1: Install Hyprland

### 1.1 Preflight (`00-preflight.sh`)
- Abort unless `/etc/arch-release` exists and `pacman` is present; require `yay` (offer to install it if missing).
- Refuse to run as root; use `sudo` per command.
- Detect GPU vendor (`lspci`). NVIDIA path → §1.3.
- Take snapper snapshots `pre-KWK-hyprland` for `root` and `home` if snapper is configured (skip with a warning otherwise).
- Backups happen later, per file: `03-config.sh` moves anything it replaces in `~/.config` to `backups/<timestamp>/` before linking.

### 1.2 Core packages (`01-hyprland.sh`)
```
hyprland uwsm xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
hyprpolkitagent hyprland-guiutils qt5-wayland qt6-wayland
pipewire wireplumber pipewire-pulse playerctl brightnessctl jq gum libnotify pacman-contrib
```
- Launch via **uwsm** (systemd-managed session) so GDM shows "Hyprland (uwsm-managed)" and env vars/autostart are handled cleanly.

### 1.3 NVIDIA handling
- Verify `nvidia_drm.modeset=1` is active (`/sys/module/nvidia_drm/parameters/modeset` = `Y`). The 560+ drivers default it on; only if `N`, add it via `/etc/modprobe.d/nvidia-kwk.conf` and rebuild initramfs (confirm first).
- Session env (in `env.lua`): `LIBVA_DRIVER_NAME=nvidia`, `__GLX_VENDOR_LIBRARY_NAME=nvidia`, `NVD_BACKEND=direct`, `ELECTRON_OZONE_PLATFORM_HINT=auto`, `GBM_BACKEND=nvidia-drm`.
- `cursor { no_hardware_cursors = true }` only if cursor glitches are observed (off by default, documented toggle).

**Acceptance:** selecting Hyprland at GDM logs into a working session on both monitors with the correct resolution and position. `hyprctl monitors` shows DP-3 at 0x0 and DP-2 at 2560x0.

---

## 2. Step 2: Desktop components ("extensions")

Every component is themed in §4. Items marked **core** install by default. Optional items are in §5.

| Role | Choice | Replaces (GNOME) | Why |
|---|---|---|---|
| **App menu** (core) | `rofi` (Wayland-native, now in `extra`) | Activities / app grid | Fast, full CSS-like theming, also handles clipboard, power menu and emoji modes |
| **Top bar** (core) | `waybar` (already installed) | Open Bar + Space Bar + Vitals + Multi-Monitor Bar | Floating "islands" layout, on **both** monitors |
| **Wallpaper manager** (core) | `awww` daemon (renamed `swww`, in `extra`) + `waypaper` GUI (AUR) | GNOME background | Animated transitions, per-monitor wallpapers, GUI picker that points at `~/Pictures/Wallpapers` (the KWK set) |
| Notifications (core) | `swaync` | GNOME notifications | Notification center panel + Do Not Disturb toggle |
| Lock screen (core) | `hyprlock` | GNOME lock | KWK-styled lock screen with clock and avatar |
| Idle (core) | `hypridle` | GNOME power settings | Warning notification at 9 min, lock at 10 min, screens never turn off, no auto-suspend (desktop). No dimming: `brightnessctl` can't control DisplayPort monitors |
| Auth prompts (core) | `hyprpolkitagent` | GNOME polkit | Required for GUI sudo prompts |
| Clipboard history (core) | `cliphist` + `wl-clipboard` | — | `Super+Ctrl+V` opens history in rofi |
| Screenshots (core) | `grim` + `slurp` + `satty` (annotate) | GNOME screenshot | Region / window / monitor, annotate, copy or save |
| Volume/brightness OSD (core) | `swayosd` | GNOME OSD | On-screen popup for media keys |
| Power menu (core) | `wlogout` (AUR) | GNOME power menu | Lock / logout / suspend / reboot / shutdown |
| Network / Bluetooth (core) | `network-manager-applet`, `blueman` | GNOME quick settings | Tray applets in Waybar |
| File manager (core) | `nautilus` (already present) | — | Same file manager as in GNOME |
| GTK/Qt theming (core) | `nwg-look`, `qt6ct`, `kvantum` + Catppuccin Kvantum theme | GNOME Tweaks | Keeps GTK and Qt apps on Catppuccin Mocha |

**Acceptance:** after login: bar on both monitors, KWK wallpaper on both, `Super+Space` opens the menu, notifications appear, lock and idle work, polkit prompts appear (test: `pkexec true`).

---

## 3. Step 3: Keyboard shortcuts

### 3.1 Required bindings

| Keys | Action | Implementation |
|---|---|---|
| `Super + Space` | Application menu | `rofi -show drun` |
| `Ctrl + Alt + 1` | Active window → **top-left** quarter | `kwk-snap tl` |
| `Ctrl + Alt + 2` | Active window → **top-right** quarter | `kwk-snap tr` |
| `Ctrl + Alt + 3` | Active window → **bottom-right** quarter | `kwk-snap br` |
| `Ctrl + Alt + 4` | Active window → **bottom-left** quarter | `kwk-snap bl` |
| `Ctrl + Shift + 1` | Move active window to **Display 1** (DP-3) | `hl.dsp.window.move({ monitor = "DP-3" })` |
| `Ctrl + Shift + 2` | Move active window to **Display 2** (DP-2) | `hl.dsp.window.move({ monitor = "DP-2" })` |
| `Super + T` | Terminal (kitty) | changed from Ctrl+T, see 3.3 |
| `Super + B` | Default browser (Brave, via `xdg-settings`) | changed from Ctrl+B, see 3.3 |
| `Super + E` | File manager (Nautilus) | `nautilus --new-window` |
| `Super + Shift + Space` | Switch the **current workspace** between tiling and floating mode | Lua function `kwk.float_mode()` in `kwk.lua` (§3.2b) |
| `Super + V` | Toggle floating for the **active window** only | `hl.dsp.window.float({ action = "toggle" })` |
| `Super + Ctrl + Space` | Jump focus between the **tiled** and **floating** windows of the workspace | Lua `kwk.layer_focus()` in `kwk.lua` (floating window is raised) |

### 3.2 Corner snapping behaviour (`bin/kwk-snap`)
- Reads the focused monitor's geometry and **reserved area** (`hyprctl -j monitors`), so the window never covers Waybar. Respects `gaps_out` / `gaps_in`.
- Sets the window floating, then resizes to exactly ½ × ½ of the usable area and moves it to that quadrant **on the monitor the window is currently on**.
- Pressing the same corner again returns the window to tiled (toggle).
- On your 2560×1080 ultrawides a quarter is about 1270×520. Optional variant (config flag `KWK_SNAP_MODE=thirds`): halves become thirds. Default is quarters, as requested.
- Ctrl+Shift+N follows the window's focus onto the target display, and the window keeps its float/snap state.
- Implementation: `kwk.snap()` in `config/hypr/kwk.lua` (the Lua API exposes `monitor.reserved`); `bin/kwk-snap` just calls it through `hyprctl eval` for scripts.

### 3.2b Tiling ⇄ floating mode (`Super+Shift+Space` or `Super+Shift+V`)
- Scope: the **active workspace** only. Each workspace remembers its own mode; all start in **tiling**.
- Turning floating mode **on**: every window on the workspace is floated, keeping its current size and position (so nothing jumps), then
  windows that would be off-screen are centred. New windows opened on that workspace while the mode is on also float
  (`hl.on("window.open", …)` checks the per-workspace state table).
- Turning it **off**: every window on the workspace is set back to tiled, and the layout reflows.
- Feedback: a 1.5 s Hyprland notification "Workspace N: floating" or "tiling", plus a labelled pill in the Waybar left island
  next to the logo: `󰕰 Tile` (blue text on surface1) or ` Float` (crust text on peach). Clicking the pill toggles the mode.
  Custom module `scripts/floatmode` reads the state file in `$XDG_RUNTIME_DIR`; refreshed by signal 8 on toggle and workspace change.
- `Super+V` keeps toggling a single window, independent of the workspace mode. `Ctrl+Alt+1–4` snaps still work in both modes.
- Implemented in Lua (`kwk.lua`): `hl.get_active_workspace()`, `hl.get_workspace_windows()`,
  `hl.dsp.window.float({ action = "enable"|"disable", window = "address:0x…" })` via `hl.dispatch` (selector key confirmed in the wiki).
  State lives in `$XDG_RUNTIME_DIR/kwk-hypr-float` so it survives config reloads and is readable by Waybar.

### 3.3 ⚠ Conflict: Ctrl+T and Ctrl+B
Hyprland binds are global: they **take the key away from every app**. That means:
- `Ctrl+T` would stop opening new tabs in Brave, Firefox, Nautilus and Rider.
- `Ctrl+B` is the tmux prefix, Bold in editors, Brave's bookmarks bar, and Rider/VS Code "Go to declaration / toggle sidebar".

**Decision (2026-12-02): `Super+T` / `Super+B`.** No app loses a shortcut. Ctrl+T and Ctrl+B are left unbound.

### 3.4 Sensible defaults (also installed, all listed in the cheat sheet)

| Keys | Action |
|---|---|
| `Super + Q` | Close window |
| `Super + F` / `Super + Shift + F` | Fullscreen / maximize |
| `Super + ←↑→↓` and `Super + H J K L` | Move focus |
| `Super + Shift + ←↑→↓` / `HJKL` | Move window in the tiling layout |
| `Super + Ctrl + ←↑→↓` | Resize |
| `Super + 1…0` / `Super + Shift + 1…0` | Go to workspace / send window to workspace |
| `Super + Tab` | Previous workspace |
| `Super + Escape` | Lock (hyprlock) |
| `Super + Shift + Escape` | Power menu (wlogout) |
| `Super + Shift + V` | Clipboard history |
| `Super + N` | Notification center (swaync) |
| `Super + W` | Wallpaper picker (waypaper) |
| `Print` / `Shift+Print` / `Super+Shift+S` | Screenshot monitor / window / region → satty |
| `Super + /` | Keybind cheat sheet (generated from `binds.lua`) |
| Media / volume keys | wpctl + playerctl via swayosd |
| `Super + LMB / RMB drag` | Move / resize window |

**Workspaces:** 1–5 live on Display 1, 6–10 on Display 2 (`workspace_rule` with `monitor` + `persistent`), so the bar always shows each screen's own pills. Mirrors Space Bar's "show empty workspaces".

**Acceptance:** every binding in 3.1 works on both monitors. Corner snaps never overlap the bar. `Super+Shift+Space` floats and re-tiles all windows on the current workspace, new windows follow the mode, and other workspaces are unaffected. `Super+Ctrl+Space` jumps focus between the tiled and floating windows of the workspace. The Waybar float pill flips with the mode, and the CAPS pill appears/disappears within a keypress of Caps Lock. `Super+/` lists every binding.

---

## 4. Step 4: KWK styling

### 4.1 Single source of truth
`config/hypr/colors.lua` + `theme/kwk-colors.css` + `theme/kwk-colors.rasi` are generated from one palette table by `bin/kwk-hypr-theme` (Catppuccin Mocha):

| Token | Hex | Used for |
|---|---|---|
| crust | `#11111b` | bar background, shadows |
| mantle | `#181825` | island fill (α 0.88) |
| base | `#1e1e2e` | menus, rofi, lock |
| surface0 / surface1 | `#313244` / `#45475a` | inactive pills, borders |
| overlay0 | `#6c7086` | inactive window border |
| text / subtext0 | `#cdd6f4` / `#a6adc8` | foreground |
| **blue (accent)** | `#89b4fa` | active border, active workspace, highlights |
| mauve / lavender | `#cba6f7` / `#b4befe` | gradient partner for active border |
| green / peach / red | `#a6e3a1` / `#fab387` / `#f38ba8` | status (ok / warn / crit) |

### 4.2 Hyprland look (ported from Tiling Shell + rounded corners + Blur my Shell)
- `gaps_in = 5`, `gaps_out = 10` (≈ Tiling Shell 10/10 visually), `border_size = 2`
- Active border: blue→lavender gradient, 45°. Inactive: `overlay0` at α 0.67.
- `rounding = 12` (matches rounded-window-corners 12px), `rounding_power = 2`
- Blur on layers only (bar, rofi, swaync, wlogout), **not** on app windows (matches your "windows sharp + fast" choice).
- Shadows: soft, crust-coloured.
- Animations: bouncy spring pop-in for opening windows and moves/snaps (closest to Burn My Windows / wobbly feel), shrink-out on close, overshooting pop-in for menus/notifications, slide-fade for workspaces, and a soft blue glow that fades onto the focused window.
- Cursor: `catppuccin-mocha-blue-cursors`, size 32 (`XCURSOR_*` and `HYPRCURSOR_*`).
- Fonts: JetBrainsMono Nerd Font **Propo** 14 for UI, **Mono** 14 for terminal/code.

### 4.3 Waybar: "islands" (port of the Open Bar config)
- Floating, height 40, margin 6, island radius 14, 1px blue border at α 0.40, mantle fill at α 0.88, transparent bar background.
- **Left island:** KWK logo (`kwk-icon.png`, click → rofi; right-click → power menu) · float-mode pill (`󰕰 Tile` / ` Float`, §3.2b) · workspace pills (active = blue bg + crust text, radius 10; inactive = surface1 α 0.55; empty = subtext α 0.55) · **`󰪛 CAPS`** red pill, shown only while Caps Lock is on (any keyboard, via `hyprctl devices -j`; refreshed instantly by a non-consuming `Caps_Lock` bind sending signal 10, 3 s poll as fallback)
- **Center island:** 12h clock with weekday (click → calendar)
- **Right island:** CPU · RAM · temp (Vitals replacement) · arch updates · audio · network · bluetooth · tray · notifications bell
- Same bar on both monitors; each shows that monitor's workspaces.

### 4.4 Component themes
- **rofi:** base bg α 0.95, radius 16, blue selection pill, Papirus-Dark icons, KWK logo in the prompt, JetBrains Mono 14.
- **swaync / wlogout:** same card style (radius 16, surface1 border, blue highlights).
- **hyprlock:** blurred KWK Glyphs wallpaper, large clock, `kwk-avatar.png` in a blue ring, password field as a blue pill.
- **Wallpapers:** default `kwk-glyphs-2560x1080.png` on both displays (same as GNOME). `waypaper` lists the whole `~/Pictures/Wallpapers` KWK set. Regenerate with `kwk-rice/wallpapers/mkwalls.py`.
- **GTK:** reuse the existing `~/.config/gtk-{3,4}.0/gtk.css` "safe recolor" and gsettings (Papirus-Dark, Catppuccin cursor, prefer-dark). Shared with GNOME, nothing new.
- **Qt:** qt6ct + Kvantum Catppuccin Mocha Blue.
- **kitty / zsh / starship / fastfetch / btop / cava:** untouched, already KWK.

**Acceptance:** side-by-side screenshot vs the GNOME `hero.png` reads as the same rice. No component shows default/unthemed colours.

---

## 5. Optional modules (selectable)

Chosen in the pick-list, and also selectable at install time via a `gum` checklist (`./install.sh --choose`). Each is its own `modules/<name>.sh` and installs or removes cleanly.

Selected 2026-12-02:

| Module | What it does | Key / location | Notes |
|---|---|---|---|
| `alt-tab` | rofi window switcher with app icons, across both monitors | `Alt+Tab` / `Alt+Shift+Tab` | Themed like the app menu |
| `overview` | **Hyprspace** plugin (hyprexpo was removed from hyprland-plugins in 2026): workspace panel, click to jump or drag windows | `Super+A` | Built via `hyprpm` from inside Hyprland (plugin permission granted in `modules/lua/overview.lua`). After Hyprland updates a pacman hook reminds you to run `hyprpm update` (it can't run it: hooks are root, hyprpm is per-user); a failed build leaves the module disabled and login notifies instead of breaking. Hyprspace lists 0.57.0 as its newest tested Hyprland, so 0.57.2 is a risk |
| `dock` | `nwg-dock-hyprland`: bottom dock, auto-hide, pinned apps, blue running dots, radius 100 pill (Dash to Dock / Open Bar look) | bottom of Display 1 | Pinned: kitty, Brave, Nautilus, Rider |
| `waybar-dev` | Waybar modules: **Claude quota** (ports `claude-quota` GNOME extension), **Docker** running-container count (click → lazydocker), **weather** (`kwk-weather`: wttr.in JSON, shows location — auto by IP or set via right-click/`~/.config/kwk/weather.conf`; left-click °F⇄°C, default imperial) | right island | Claude quota uses the same endpoint as the GNOME extension (`/api/oauth/usage`, Claude Code's OAuth token, read-only, cached 4 min) |
| `dev-layout` | `kwk-dev [path]`: opens Rider (or nvim in kitty) on WS 1, kitty on WS 2 (Display 1), Brave on WS 6 (Display 2) in the given project folder | `Super+D` → rofi project picker (`~/Projects/*`) | Apps are placed with per-launch exec rules (`workspace = "N silent"`) |
| `widgets` | Port of kwk-rice desktop widgets (glowing clock, typed C# line, now playing, glass system card) as a layer-shell background layer | desktop of Display 2 | Reuses `kwk-rice/widgets/` logic; the GNOME-specific parts are rewritten with `gtk4-layer-shell` |
| `kwk-border` | Active border gradient (blue→lavender→blue) rotates slowly | all windows | Uses Hyprland's `borderangle` loop animation; costs nothing noticeable |
| `focus-mode` | Toggle: animations, blur, shadows, gaps off, swaync DND on, dock hidden. Press again to restore | `Super+Shift+G` | Indicator icon shows in Waybar while active |

Not selected (can be added later with `./install.sh --choose`): dropdown terminal, screen recording (NVENC), colour picker + OCR, night light.

---

## 6. Repository layout

```
HyprlandSetup/
├── SPEC.md
├── CLAUDE.md               compact build/reproduce reference (auto-loaded by Claude Code)
├── docs/                   mkoverview.py → KWK-Hyprland-Overview.pdf (key tables parsed from CLAUDE.md)
├── install.sh              orchestrator: --all | --only <step|module> | --choose | --remove | --list | --dry-run
├── lib.sh                  shared helpers (run, pac, aur, backup, link, hypr_check, module state)
├── 00-preflight.sh         checks, snapshot, backups                     [sudo]
├── 01-hyprland.sh          core + NVIDIA                                 [sudo]
├── 02-components.sh        bar, menu, wallpaper, notif, lock, etc.       [sudo]
├── 03-config.sh            symlink config/ → ~/.config (backs up first)
├── 04-theme.sh             palette → colors.lua/css/rasi, GTK/Qt/cursor
├── modules/                optional extras (§5): alt-tab overview dock waybar-dev
│                           dev-layout widgets kwk-border focus-mode  (+ lua/<m>.lua snippets)
├── config/
│   ├── hypr/  hyprland.lua (requires ↓) monitors.lua env.lua colors.lua
│   │          look.lua kwk.lua binds.lua rules.lua autostart.lua
│   │          hyprlock.conf hypridle.conf  (both still hyprlang)
│   ├── waybar/  config.jsonc style.css
│   ├── rofi/  config.rasi kwk.rasi
│   ├── swaync/  wlogout/  waypaper/
├── theme/                  palette + generated css/rasi
└── bin/
    ├── kwk-snap            corner snapping (wraps kwk.snap via hyprctl eval)
    ├── kwk-keys            cheat sheet (bind descriptions from hyprctl binds -j)
    ├── kwk-dev             dev layout launcher
    ├── kwk-focus           focus/game mode toggle
    ├── kwk-dock kwk-desk   dock launcher, desktop widgets
    ├── kwk-claude-quota kwk-docker-count   waybar-dev items
    ├── kwk-hypr-theme      palette.toml → colors.lua / css / rasi
    └── kwk-hypr-rescue     restore backup / reset to stock Hyprland config
```

### Script principles
- **Idempotent:** safe to rerun. `pacman --needed`, symlinks rather than copies, so `git pull` updates the live config.
  The snapper snapshot is made once per config (root/home), stale repo symlinks are pruned, a failing module is reported at the
  end (exit 1) without stopping the other modules, and a lock prevents two installers running at once.
- **Non-destructive:** every overwritten file goes to `backups/<timestamp>/` first. `kwk-hypr-rescue` restores it.
- Matches kwk-rice conventions: `set -euo pipefail`, the blue `==>` step headers, numbered steps, and `--dry-run` printing every command.
- Reuses kwk-rice assets (`kwk-icon.png`, `kwk-avatar.png`, wallpapers) by path, without duplicating them.
- Validates the config with `hyprctl reload` + `hyprctl configerrors` at the end of `03-config.sh` when run inside a Hyprland session.

---

## 7. Out of scope / risks
- **Burn My Windows / wobbly windows / magic lamp:** no exact Hyprland equivalent. Spring animations get close. Third-party effect plugins break on every Hyprland update, so they are not used by default.
- **Hyprland 0.57 Lua config** is new. The script targets the installed version and records `hyprctl version` in the backup folder. A future Hyprland update may need config tweaks (`hyprctl configerrors` will show them).
- **Global Ctrl shortcuts** (§3.3).
