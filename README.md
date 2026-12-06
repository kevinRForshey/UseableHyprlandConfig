# UseableHyprlandConfig

This is my own custom configuration for Hyprland that is intended to actually make Hyprland a bit more useable than it
typically is. This was done in a spec driven development methodology with LLM assistance.

It installs Hyprland as an **extra session next to GNOME** (picked at the GDM login screen) with a complete, themed desktop:
bar, launcher, notifications, lock screen, wallpapers, window snapping, a per-workspace floating mode and a set of
optional modules. GNOME itself is never touched.

![Catppuccin Mocha](https://img.shields.io/badge/theme-Catppuccin%20Mocha-89b4fa) ![Hyprland 0.57+](https://img.shields.io/badge/Hyprland-0.57%2B%20(Lua%20config)-b4befe)

- **Spec:** [`SPEC.md`](SPEC.md) — goals, design decisions and acceptance criteria
- **Build reference:** [`CLAUDE.md`](CLAUDE.md) — packages, config values, keybindings, verification steps
- **Printable overview:** [`docs/KWK-Hyprland-Overview.pdf`](docs/KWK-Hyprland-Overview.pdf)

## Features

- **Hyprland 0.57+ Lua config** (`hyprland.lua`, `hl.*` API) split into `env`, `monitors`, `look`, `rules`, `binds`,
  `autostart` and a helper library `kwk.lua`.
- **Catppuccin Mocha** everywhere from a single palette (`theme/palette.toml` → Lua, CSS and rasi colour files via
  `bin/kwk-hypr-theme`), blue/lavender gradient borders, active-window glow, spring ("bouncy") animations.
- **Window snapping** to screen quarters (`Ctrl+Alt+1…4`) and moving windows between displays (`Ctrl+Shift+1/2`).
- **Per-workspace tiling ⇄ floating mode** (`Super+Shift+Space`) that keeps window geometry, plus jumping focus between
  the tiled and floating layers (`Super+Ctrl+Space`).
- **Waybar** with floating "islands": logo, float-mode pill, workspaces, Caps Lock indicator, clock, system stats,
  pending updates, audio/network/bluetooth, tray and notification bell.
- **rofi** launcher, **swaync** notifications, **hyprlock/hypridle** lock screen, **wlogout** power menu,
  **awww + waypaper** wallpapers, **cliphist** clipboard history, **grim/slurp/satty** screenshots, **swayosd** OSD.
- **Keybinding cheat sheet** (`Super+/`) generated from the live binds.
- **NVIDIA-friendly** environment (tested on an RTX 5060 with `nvidia-open`).
- **Safe installer**: idempotent, `--dry-run` everywhere, backs up existing configs, takes a Snapper snapshot first,
  symlinks configs so the repo stays the source of truth, and has a rescue script.

## Requirements

- Arch Linux / EndeavourOS with `yay` (AUR packages) and `sudo`
- GNOME + GDM (Hyprland is added as a second session)
- Snapper on btrfs is recommended (a `pre-KWK-hyprland` snapshot is taken if available)
- Optional: my `kwk-rice` assets at `~/Projects/kwk-rice` (logo, avatar, widgets, wallpaper generator) and wallpapers in
  `~/Pictures/Wallpapers/kwk-*-2560x1080.png`. Without them the setup falls back to defaults.

> **Machine-specific bits:** the monitor layout (`config/hypr/monitors.lua`) is written for two 2560x1080 displays
> (`DP-3` left/primary, `DP-2` right), and workspaces 1–5 / 6–10 are pinned to them. Adjust that file (and the dock
> output `-o DP-3` in `bin/kwk-dock`) for your own setup before installing.

## Install

```bash
git clone https://github.com/kevinRForshey/UseableHyprlandConfig.git
cd UseableHyprlandConfig

./install.sh --all --dry-run     # preview every command, changes nothing
./install.sh --all               # steps 00–04 + all optional modules
```

Then log out, choose **Hyprland (uwsm-managed)** at GDM and log in. The overview plugin can only be built from inside a
running Hyprland session, so afterwards run:

```bash
./install.sh --only overview
```

Other installer options:

| Command | What it does |
|---|---|
| `./install.sh --only <step\|module>` | Run one step (`00`…`04`) or one module (`dock`, `overview`, …) |
| `./install.sh --choose` | Pick steps/modules from a checklist |
| `./install.sh --remove <module>` | Cleanly uninstall an optional module |
| `./install.sh --list` | Show steps, modules and what's installed |
| add `--dry-run` / `-n` | Print commands without changing anything |

Re-running `./install.sh --all` is safe.

### Install steps

| Step | Does |
|---|---|
| `00-preflight` | Sanity checks (NVIDIA KMS, monitors, assets), takes a Snapper safety snapshot |
| `01-hyprland` | Hyprland, uwsm, portals, polkit agent, PipeWire |
| `02-components` | Bar, launcher, notifications, lock/idle, clipboard, screenshots, theming tools (pacman + AUR) |
| `03-config` | Backs up existing configs, symlinks `config/*` → `~/.config/*` and `bin/*` → `~/.local/bin`, validates the config |
| `04-theme` | Qt theming (qt6ct + Kvantum Catppuccin), cursor theme, asset checks — GTK follows GNOME, which is left alone |

### Optional modules

| Module | Summary |
|---|---|
| `alt-tab` | `Alt+Tab` / `Alt+Shift+Tab` window switcher (rofi) |
| `overview` | Workspace overview (`Super+A`) via the Hyprspace plugin |
| `dock` | Auto-hiding nwg-dock-hyprland on the primary display |
| `waybar-dev` | Waybar items: Claude Code usage quota, running Docker containers (click → lazydocker), weather (°F/°C toggle, location picker) |
| `dev-layout` | `Super+D`: pick a project in `~/Projects` and open editor, terminal and browser on the right workspaces |
| `widgets` | Desktop widgets (clock, now playing, system card) on the second display |
| `kwk-border` | Rotating blue → lavender active border |
| `focus-mode` | `Super+Shift+G`: turns off animations/blur/gaps, enables Do Not Disturb, hides the dock |

## Key bindings (highlights)

| Keys | Action |
|---|---|
| `Super+Space` | App launcher |
| `Super+T` / `Super+B` / `Super+E` | Terminal (kitty) / browser / file manager |
| `Super+Q` | Close window |
| `Super+F` / `Super+Shift+F` | Fullscreen / maximize |
| `Super+V` | Toggle floating for this window |
| `Super+Shift+Space` | Workspace tiling ⇄ floating mode |
| `Super+Ctrl+Space` | Jump focus between tiled and floating windows |
| `Ctrl+Alt+1…4` | Snap window to a screen quarter |
| `Ctrl+Shift+1/2` | Move window to display 1 / 2 |
| `Super+1…0` / `Super+Shift+1…0` | Go to / send window to workspace |
| `Super+Arrows` / `Super+Shift+Arrows` / `Super+Ctrl+Arrows` | Focus / move / resize |
| `Super+Ctrl+V` | Clipboard history |
| `Super+Shift+S` / `Print` | Screenshot region / monitor (annotate with satty) |
| `Super+N` | Notification centre |
| `Super+W` | Wallpaper picker |
| `Super+Escape` / `Super+Shift+Escape` | Lock / power menu |
| `Super+/` | Show all key bindings |

The full list lives in [`CLAUDE.md`](CLAUDE.md#keybindings) and the PDF overview.

## Repository layout

```
├── install.sh            entry point (steps + modules)
├── lib.sh                shared helpers (dry-run, pacman/AUR, backup, symlink, …)
├── 00-preflight.sh … 04-theme.sh
├── modules/<m>.sh        optional modules (install | remove)
├── modules/lua/<m>.lua   Hyprland config fragments loaded per module
├── config/               hypr/ waybar/ rofi/ swaync/ wlogout/ waypaper/ nwg-dock-hyprland/
├── theme/palette.toml    single colour source
├── bin/                  kwk-* helper scripts (snap, keys, theme, rescue, dev, focus, weather, …)
└── docs/                 mkoverview.py → KWK-Hyprland-Overview.pdf
```

## If something goes wrong

- Pick **GNOME** at GDM — it is untouched.
- From a TTY (`Ctrl+Alt+F3`): `kwk-hypr-rescue` restores the most recent config backup; `--stock` writes Hyprland's
  example config instead.
- Roll back with Snapper: `snapper -c root list` / `snapper -c home list`, or `btrfs-assistant`.

## License

See [`LICENSE`](LICENSE).
