# KWK Hyprland — build & reproduce reference

Compact, authoritative reference for building/rebuilding this project. Rationale and acceptance
criteria live in `SPEC.md`; **if the two disagree, this file wins** (update both).
The `## Keybindings` tables below are parsed by `docs/mkoverview.py` → `docs/KWK-Hyprland-Overview.pdf`.
After changing anything here, regenerate: `python3 docs/mkoverview.py` (needs `reportlab`, `pillow`).

## Status
- 2026-12-02: **all scripts, configs and modules written**; validated offline (`Hyprland --verify-config` with every module = `config ok`,
  `bash -n`, `luac -p`, `./install.sh --all --dry-run` exit 0). Not yet run for real. Next: run `./install.sh --all`, log into
  Hyprland, then `./install.sh --only overview` (plugin builds need a running Hyprland) and check "Verify live" below.
- 2026-12-03: weather → own `kwk-weather` (location + °F/°C toggle, default imperial), replaced wttrbar.
- 2026-12-03: monitors never DPMS-off on idle; autostart Brave (Display 1) + kitty (Display 2).
- 2026-12-03: made re-runs safe (see Decisions log "Re-runs"); added `Super+Ctrl+Space`, bouncy window animations + active glow.
- Build order: `00-preflight` → `01-hyprland` → `02-components` → `03-config` → `04-theme` → `modules/*`.

## Hard rules
1. **Hyprland 0.57+ uses Lua config** (`~/.config/hypr/hyprland.lua`, API `hl.*`). Reference example:
   `/usr/share/hypr/hyprland.lua`, type stubs: `/usr/share/hypr/stubs/hl.meta.lua`. Never write hyprlang `.conf` for Hyprland itself
   (exception: `hyprlock.conf` / `hypridle.conf`, which still use hyprlang).
   Bind syntax: `hl.bind("SUPER + T", hl.dsp.exec_cmd("kitty"))`; options via `hl.config({ general = {...} })`.
   Check the stubs before using any `hl.*` call not shown in the example.
2. **Do not touch GNOME** (dconf, extensions, GDM). Hyprland is an extra session chosen at GDM.
3. Idempotent + non-destructive: `pacman -S --needed`, symlink `config/*` → `~/.config/*`, back up any existing
   target to `backups/<YYYYmmdd-HHMMSS>/` first. Snapper snapshot `pre-KWK-hyprland` (root + home) before installing.
4. Scripts: bash, `set -euo pipefail`, no root (sudo per command), step header
   `printf '\n\e[1;38;2;137;180;250m==> %s\e[0m\n'`, support `--dry-run`. Repo pkgs via pacman, AUR via `yay` only.
5. Reuse kwk-rice assets by path, don't copy: `~/Projects/kwk-rice/{kwk-icon.png,kwk-avatar.png,widgets/,wallpapers/mkwalls.py}`,
   wallpapers in `~/Pictures/Wallpapers/kwk-*-2560x1080.png`.
6. Validate at end of `03-config.sh` when inside Hyprland: `hyprctl reload && hyprctl configerrors` must be empty.
7. Shell aliases: `cat` is aliased to `bat` on this machine — use `command cat` in interactive checks.

## Machine facts (verified 2026-12-02)
| Item | Value |
|---|---|
| OS | EndeavourOS (Arch), `yay`, zsh + starship, kitty |
| GPU | NVIDIA RTX 5060 (GB206), `nvidia-open` 620.73, `egl-wayland`, `libva-nvidia-driver` |
| Kernels | `linux-lts` 6.18 (booted), `linux` |
| Monitors | Display 1 = `DP-3` 2560x1080@60 pos 0x0 scale 1 (primary) · Display 2 = `DP-2` 2560x1080@60 pos 2560x0 scale 1 |
| Browser | Brave (`brave-browser.desktop`) |
| Pre-existing | `hyprland 0.57.2`, `waybar`, `wofi`, `kitty`, `hyprland-guiutils`; old hyprlang `~/.config/hypr/hyprland.conf` (back up, replace) |

## Decisions log
- Terminal/browser on **Super+T / Super+B**, not Ctrl+T/Ctrl+B (global binds would steal new-tab, tmux prefix, Bold, Rider go-to-decl).
- File manager on **Super+E** (Nautilus).
- **Super+Shift+Space** (also **Super+Shift+V**) = per-workspace tiling⇄floating mode (all windows + new ones); **Super+V** stays per-window.
  Clipboard history moved to **Super+Ctrl+V** (2026-12-03, user request).
  `kwk.float_mode()` in `kwk.lua`: set of workspace ids persisted in `$XDG_RUNTIME_DIR/kwk-hypr-float` (survives reloads);
  on → float all keeping geometry, `window.open`/`window.move_to_workspace` float arrivals; off → tile all. Notify + Waybar
  icon (signal 8). Selector key is `window` (accepts `address:0x…`). Workspaces/windows from `hl.*` are **userdata**, not tables — never `type(x) == "table"`-check them.
- Session services start from `autostart.lua` via `uwsm app --`, **never** as systemd user units (those would also start in GNOME).
- Overview plugin = **Hyprspace** (hyprexpo removed upstream). Its options are only set when `hl.get_loaded_plugins()` lists it.
- Waypaper's `config.ini` is **seeded (copied)**, not linked, because waypaper rewrites it. Same for qt6ct/Kvantum configs.
- Launcher **rofi** (not wofi/hyprlauncher). Wallpaper **awww** (ex-swww) + **waypaper**. Notifications **swaync**.
- Workspaces 1–5 pinned to DP-3, 6–10 to DP-2 (persistent).
- No Burn-My-Windows/wobbly ports; spring animations instead. Blur on layers only, not app windows.
- hypridle: no dimming (DP monitors don't support brightnessctl); lock 600 s, **monitors never turn off** (no DPMS listener, 2026-12-03 user request), never suspend.
- Startup apps (`autostart.lua`): Brave on WS1 (Display 1, focused), kitty on WS6 (Display 2, `silent`), via `hl.exec_cmd(cmd, { workspace = … })`.
- **Re-runs**: `./install.sh --all` is safe to repeat. Snapper snapshot once per config (root/home checked separately); stale repo
  symlinks pruned in `03-config`; a failing module is reported at the end (exit 1) instead of aborting the rest; `flock` blocks
  concurrent runs; `sudo_init` asks for sudo once (refuses to start without a terminal) and keeps it alive for yay/hyprpm;
  match the dock with `pgrep -f` (process names cap at 15 chars, `-x nwg-dock-hyprland` never matches); `grep -q` never reads a pipeline (pipefail + SIGPIPE false negatives) — use `<<<"$(cmd || true)"`.
- Optional modules selected: `alt-tab overview dock waybar-dev dev-layout widgets kwk-border focus-mode`.
  Not selected: dropdown terminal, screen recording, color picker/OCR, night light.

## Packages
```
# 01-hyprland (pacman)
hyprland uwsm xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
hyprpolkitagent hyprland-guiutils qt5-wayland qt6-wayland
pipewire wireplumber pipewire-pulse playerctl brightnessctl jq gum libnotify pacman-contrib
# 02-components (pacman)
rofi waybar awww swaync hyprlock hypridle cliphist wl-clipboard
grim slurp satty swayosd network-manager-applet blueman nautilus
nwg-look qt6ct kvantum papirus-icon-theme ttf-jetbrains-mono-nerd pavucontrol
# 02-components (AUR)
waypaper wlogout kvantum-theme-catppuccin-git catppuccin-cursors-mocha
# modules
dock:       nwg-dock-hyprland
overview:   hyprpm cmake meson cpio pkgconf git gcc, then (inside Hyprland):
            hyprpm update; hyprpm add https://github.com/KZDKM/Hyprspace; hyprpm enable Hyprspace
            (hyprexpo was removed from hyprland-plugins in 2026)
waybar-dev: lazydocker (weather = bin/kwk-weather: curl + jq + wttr.in, no AUR pkg)
widgets:    gtk4-layer-shell python-gobject
```

## NVIDIA env (`env.lua`)
`LIBVA_DRIVER_NAME=nvidia` · `__GLX_VENDOR_LIBRARY_NAME=nvidia` · `GBM_BACKEND=nvidia-drm` · `NVD_BACKEND=direct` ·
`ELECTRON_OZONE_PLATFORM_HINT=auto`. Also `XCURSOR_THEME`/`HYPRCURSOR_THEME=catppuccin-mocha-blue-cursors`,
`XCURSOR_SIZE`/`HYPRCURSOR_SIZE=32`, `QT_QPA_PLATFORMTHEME=qt6ct`.
Check `/sys/module/nvidia_drm/parameters/modeset` = `Y`; only if not, add `options nvidia_drm modeset=1 fbdev=1`
to `/etc/modprobe.d/nvidia-kwk.conf` + `sudo mkinitcpio -P` (ask first). `cursor.no_hardware_cursors` stays off unless glitches.

## Palette (Catppuccin Mocha) — single source `theme/palette.toml`
| Token | Hex | Use |
|---|---|---|
| crust | `#11111b` | bar bg, shadows, text on blue |
| mantle | `#181825` | island fill α 0.88 |
| base | `#1e1e2e` | rofi, swaync, hyprlock, menus |
| surface0 | `#313244` | inputs, sub-menus |
| surface1 | `#45475a` | inactive pills α 0.55, card borders |
| overlay0 | `#6c7086` | inactive window border (`rgba(6c7086aa)`) |
| text | `#cdd6f4` | foreground |
| subtext0 | `#a6adc8` | empty workspaces α 0.55, secondary |
| blue | `#89b4fa` | **accent**: active border, active ws, selection |
| lavender | `#b4befe` | border gradient partner |
| mauve | `#cba6f7` | headings, highlights |
| green / peach / red | `#a6e3a1` / `#fab387` / `#f38ba8` | ok / warn / critical |

## Config values
| Area | Setting | Value |
|---|---|---|
| general | gaps_in / gaps_out / border_size | 5 / 10 / 2 |
| general | active_border | `rgba(89b4faff) rgba(b4befeff)` 45° (rotating if `kwk-border`) |
| general | inactive_border | `rgba(6c7086aa)` |
| general | layout / resize_on_border | dwindle / true |
| decoration | rounding / rounding_power | 12 / 2 |
| decoration | active / inactive opacity | 1.0 / 1.0 |
| decoration | shadow | enabled, range 12, render_power 3, color `0xaa11111b` |
| decoration | blur | enabled, size 6, passes 2, vibrancy 0.17; layers only (`waybar rofi swaync-* logout_dialog`) |
| animations | windows / windowsIn / windowsMove | spring `easy` (mass 1, stiffness 238, damping 24) / spring `bouncy` (stiffness 260, damping 16) popin 80% / `bouncy` |
| animations | windowsOut / layersIn | popin 75% easeOutQuint / popin 90% `easeOutBack` (overshoot) |
| animations | fadeSwitch / fadeShadow / fadeGlow | easeOutQuint 3 / 3 / 4 |
| decoration | glow | active only: blue α 0.45, range 14, render_power 3 (inactive α 0) |
| animations | workspaces | slidefade 20%, speed 4, easeOutQuint |
| animations | borderangle (`kwk-border`) | loop, speed 80, linear |
| dwindle | preserve_split / smart_split | true / false (0.57 has no `pseudotile` option; `Super+P` still pseudo-tiles) |
| input | kb_layout / follow_mouse / sensitivity | us / 1 / 0 |
| misc | force_default_wallpaper / disable_hyprland_logo / disable_splash_rendering | 0 / true / true |
| misc | focus_on_activate | true |
| cursor | theme / size | catppuccin-mocha-blue-cursors / 32 |
| fonts | UI / code | JetBrainsMono Nerd Font Propo 14 / JetBrainsMono Nerd Font Mono 14 |
| hypridle | lock / dpms off / suspend | 600 s / never / never (warn notify at 540 s) |
| hyprlock | look | blurred `kwk-glyphs` wallpaper (passes 3), clock 96 pt blue, `kwk-avatar.png` in 3 px blue ring, base-coloured input pill w/ blue outline |
| wallpaper | default (both displays) | `~/Pictures/Wallpapers/kwk-glyphs-2560x1080.png`, awww transition `grow` 1.2 s |
| waybar | bar | top, both outputs, height 40, margin 6, bg transparent |
| waybar | islands | mantle α 0.88, 1 px blue α 0.40 border, radius 14, shadow |
| waybar | left island | KWK logo (L-click rofi, R-click wlogout) · float-mode pill (` Float` peach / `󰕰 Tile` blue, click toggles) · workspaces (active blue/crust radius 10 pad 12; inactive surface1 α 0.55; empty subtext α 0.55) · `󰪛 CAPS` red pill while Caps Lock is on (hidden otherwise; signal 10 from a non-consuming `Caps_Lock` bind + 3 s poll) |
| waybar | center island | clock `%a %I:%M %p`, click → calendar tooltip |
| waybar | right island | cpu · memory · temperature · updates (`checkupdates`) · [claude quota · docker · weather] · pulseaudio · network · bluetooth · tray · swaync bell · [focus-mode icon] |
| rofi | window | base α 0.95, radius 16, 2 px surface1 border, width 720, icons Papirus-Dark, selection blue pill w/ crust text |
| kwk-snap | quarters | ½×½ of monitor minus reserved (bar) and gaps; same key again → back to tiled |
| float mode | default / scope | tiling on every workspace / per workspace, remembered until logout |
| dock | nwg-dock-hyprland | bottom, DP-3, autohide, icon 52, radius 100, base α 0.78; pinned kitty, brave, nautilus, rider |

## Keybindings
`[module]` = only when that optional module is installed. `kwk-keys` (Super+/) lists every bind's `description` from `hyprctl binds -j` (offline: parses `binds.lua`); keep these tables in sync.

### Required
| Keys | Action | How |
|---|---|---|
| `Super+Space` | Application menu | `rofi -show drun` |
| `Super+T` | Terminal | `kitty` |
| `Super+B` | Default browser | `uwsm app -- "$(xdg-settings get default-web-browser)"` |
| `Super+E` | File manager | `nautilus --new-window` |
| `Ctrl+Alt+1` | Window → top-left quarter | Lua `kwk.snap("tl")` |
| `Ctrl+Alt+2` | Window → top-right quarter | Lua `kwk.snap("tr")` |
| `Ctrl+Alt+3` | Window → bottom-right quarter | Lua `kwk.snap("br")` |
| `Ctrl+Alt+4` | Window → bottom-left quarter | Lua `kwk.snap("bl")` |
| `Ctrl+Shift+1` | Move window to Display 1 (DP-3) | `hl.dsp.window.move({ monitor = "DP-3" })` |
| `Ctrl+Shift+2` | Move window to Display 2 (DP-2) | `hl.dsp.window.move({ monitor = "DP-2" })` |
| `Super+Shift+Space` | Workspace: tiling ⇄ floating mode | Lua `kwk.float_mode()` in `kwk.lua` |
| `Super+Shift+V` | Workspace: tiling ⇄ floating mode (alt key) | same as `Super+Shift+Space` |
| `Super+Ctrl+Space` | Focus: jump between tiled ⇄ floating windows | Lua `kwk.layer_focus()` (most recent of the other kind; floats raised) |

### Windows
| Keys | Action | How |
|---|---|---|
| `Super+Q` | Close window | `hl.dsp.window.close()` |
| `Super+F` | Fullscreen | fullscreen mode 0 |
| `Super+Shift+F` | Maximize (keep bar + gaps) | fullscreen mode 1 |
| `Super+V` | Toggle floating (this window only) | `hl.dsp.window.float({ action = "toggle" })` |
| `Super+P` | Pseudo-tile | `hl.dsp.window.pseudo()` |
| `Super+J` | Toggle split direction | `hl.dsp.layout("togglesplit")` |
| `Super+←↑→↓` | Move focus | also `Super+H/K/L` (J is split) |
| `Super+Shift+←↑→↓` | Move window in layout | swap in direction |
| `Super+Ctrl+←↑→↓` | Resize window | 40 px steps, repeating |
| `Super+LMB drag` | Move window | mouse bind |
| `Super+RMB drag` | Resize window | mouse bind |
| `Alt+Tab` | Window switcher | `rofi -show window` [alt-tab] |
| `Alt+Shift+Tab` | Window switcher (reverse) | [alt-tab] |

### Workspaces & displays
| Keys | Action | How |
|---|---|---|
| `Super+1…5` | Workspace 1–5 (Display 1) | `hl.dsp.focus({ workspace = n })` |
| `Super+6…0` | Workspace 6–10 (Display 2) | same |
| `Super+Shift+1…0` | Send window to workspace | `hl.dsp.window.move({ workspace = n })` |
| `Super+Tab` | Previous workspace | `previous` |
| `Super+Scroll` | Next / previous workspace | `e+1` / `e-1` |
| `Super+A` | Workspace overview | `hl.plugin.overview.toggle()` (Hyprspace) [overview] |
| `Super+Shift+←/→` at screen edge | Push window onto the other display | layout move crosses monitors at the edge |

### System & tools
| Keys | Action | How |
|---|---|---|
| `Super+Escape` | Lock screen | `loginctl lock-session` → hypridle → `hyprlock` |
| `Super+Shift+Escape` | Power menu | `wlogout` |
| `Super+N` | Notification center | `swaync-client -t -sw` |
| `Super+Ctrl+V` | Clipboard history | `cliphist list \| rofi -dmenu \| cliphist decode \| wl-copy` |
| `Super+W` | Wallpaper picker | `waypaper` |
| `Print` | Screenshot: monitor → annotate | `grim -o <focused> - \| satty -f -` |
| `Shift+Print` | Screenshot: window → annotate | grim -g active window geometry |
| `Super+Shift+S` | Screenshot: region → annotate | `grim -g "$(slurp)" - \| satty -f -` |
| `Super+/` | Keybinding cheat sheet | `kwk-keys` |
| `Super+D` | Dev layout (pick project) | `kwk-dev` [dev-layout] |
| `Super+Shift+G` | Focus / game mode toggle | `kwk-focus` [focus-mode] |
| `Super+Shift+R` | Reload Hyprland + Waybar | `hyprctl reload; pkill -SIGUSR2 waybar` |
| `Super+Shift+Q` | Exit Hyprland | `uwsm stop` |
| Volume / mute keys | Volume with OSD | `swayosd-client --output-volume raise\|lower\|mute-toggle` |
| Media keys | Play/pause, next, previous | `playerctl` |

## Optional modules (`modules/<name>.sh`, each install/remove clean)
| Module | Summary |
|---|---|
| `alt-tab` | rofi `window` mode, icons, both monitors; Alt+Tab / Alt+Shift+Tab |
| `overview` | Hyprspace via hyprpm (build only inside Hyprland), Super+A; `hyprpm` plugin permission; pacman hook *reminds* to run `hyprpm update` (hooks run as root, hyprpm is per-user); left disabled if the build fails |
| `dock` | nwg-dock-hyprland on DP-3, autohide, Open Bar-style pill, blue running dots |
| `waybar-dev` | `kwk-claude-quota`: GET `api.anthropic.com/api/oauth/usage` with Claude Code's OAuth token from `~/.claude/.credentials.json` (read-only, header `anthropic-beta: oauth-2025-04-20`, 4 min cache), same source as the GNOME extension; `kwk-docker-count` (click → lazydocker); `kwk-weather` (wttr.in `?format=j1`, cached 20 min per location in `$XDG_RUNTIME_DIR`; text = icon, temp, location name; left-click imperial⇄metric (default imperial), right-click rofi location prompt (`auto` = IP), middle-click refresh; settings `~/.config/kwk/weather.conf` `UNITS`/`LOCATION`/`LABEL`; signal 11; bare 5-digit ZIP gets `,usa`). Items live in `config.jsonc` and hide until installed |
| `dev-layout` | `kwk-dev [path]`: rofi picks `~/Projects/*`; Rider (Toolbox `.desktop`, opens the `.sln`) or nvim in kitty WS1, kitty WS2, browser WS6; placed with `exec_cmd(cmd, { workspace = "N silent" })` |
| `widgets` | `bin/kwk-desk` (Python + gtk4-layer-shell, `LD_PRELOAD`ed): clock, typed C# line, now playing, glass card fed by `kwk-rice/widgets/kwk-widget-stats`; background layer, Display 2 |
| `kwk-border` | rotating blue→lavender active border (`borderangle` loop) |
| `focus-mode` | `kwk-focus`: on = `hyprctl eval hl.config{…}` (animations/blur/shadows/gaps off), swaync DND, dock killed; off = `hyprctl reload`; Waybar indicator (signal 9) |

## Layout
```
HyprlandSetup/
├── CLAUDE.md  SPEC.md
├── install.sh            --all | --only <step|module> | --choose | --remove <m> | --list | -n
├── lib.sh                shared helpers: run/pac/aur/backup/link/hypr_check/mod_*
├── 00-preflight.sh  01-hyprland.sh  02-components.sh
├── 03-config.sh  04-theme.sh
├── modules/<m>.sh        install|remove: alt-tab overview dock waybar-dev
│                         dev-layout widgets kwk-border focus-mode
├── modules/lua/<m>.lua   → ~/.config/hypr/modules/ (loaded by hyprland.lua)
├── config/hypr/          hyprland colors env monitors look rules kwk
│                         binds autostart (*.lua) + hyprlock/hypridle.conf
├── config/               waybar/ (+scripts/) rofi/ swaync/ wlogout/
│                         waypaper/ (seed) nwg-dock-hyprland/
├── theme/palette.toml    → colors.lua, kwk-colors.css, kwk-colors.rasi
│                           (generated by bin/kwk-hypr-theme)
├── bin/                  kwk-keys kwk-snap kwk-hypr-theme kwk-hypr-rescue
│                         kwk-dev kwk-dock kwk-desk kwk-focus
│                         kwk-claude-quota kwk-docker-count kwk-weather
└── docs/mkoverview.py    → docs/KWK-Hyprland-Overview.pdf
```

## Verify
Offline (any session): `Hyprland --verify-config -c config/hypr/hyprland.lua` · `./install.sh --all --dry-run`.
Verify live (first Hyprland login): Ctrl+Alt+1–4 land in the right quarter on both displays (reserved-area/coords assumptions in
`kwk.snap`), Super+Shift+Space round-trips geometry, Waybar float icon flips, Alt+Tab rofi keys, kwk-desk placement, overview build.
```
hyprctl version; hyprctl configerrors          # empty
hyprctl monitors -j | jq '.[] | {name,x,y,width,height}'
hyprctl binds -j | jq length
pkexec true                                    # polkit prompt appears
notify-send KWK test                           # swaync shows it
```

## Rescue
From a TTY (Ctrl+Alt+F3): `kwk-hypr-rescue` restores the latest `backups/` set; `--stock` writes Hyprland's example
config. Or just pick GNOME at GDM — it's untouched. Snapper: `snapper -c home list` / `btrfs-assistant`.
