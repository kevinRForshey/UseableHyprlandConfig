#!/usr/bin/env python3
"""Build docs/KWK-Hyprland-Overview.pdf: components, configuration values and every shortcut.
All tables are parsed from ../CLAUDE.md (keys, palette, values, modules, machine facts) and
../SPEC.md §2 (components), so the PDF never drifts from the reference files.
usage: python3 docs/mkoverview.py      (needs reportlab + pillow)
Style matches kwk-rice/docs/mkguide.py (KWK Neovim guide)."""
import os, re
from reportlab.lib.pagesizes import letter
from reportlab.lib.units import inch
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.enums import TA_CENTER
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.graphics.shapes import Drawing, Rect, String, Line
from reportlab.platypus import (BaseDocTemplate, PageTemplate, Frame, Paragraph, Spacer, Table, TableStyle,
                                PageBreak, KeepTogether, NextPageTemplate, CondPageBreak)

HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.dirname(HERE)
OUT = os.path.join(HERE, "KWK-Hyprland-Overview.pdf")
RICE = os.path.expanduser("~/Projects/kwk-rice")

# ── fonts ───────────────────────────────────────────────────────────────────
T = "/usr/share/fonts/TTF/JetBrainsMonoNerdFont%s-%s.ttf"
for name, fam, w in [("Body", "Propo", "Regular"), ("Body-B", "Propo", "Bold"), ("Body-I", "Propo", "Italic"),
                     ("Body-XB", "Propo", "ExtraBold"), ("Mono", "Mono", "Regular"), ("Mono-B", "Mono", "Bold")]:
    pdfmetrics.registerFont(TTFont(name, T % (fam, w)))
pdfmetrics.registerFontFamily("Body", normal="Body", bold="Body-B", italic="Body-I", boldItalic="Body-B")

# ── Catppuccin: Mocha chrome, Latte paper ───────────────────────────────────
M = dict(base="#1e1e2e", mantle="#181825", crust="#11111b", text="#cdd6f4", sub="#a6adc8", s0="#313244", s1="#45475a",
         ov0="#6c7086", blue="#89b4fa", lav="#b4befe", mauve="#cba6f7", green="#a6e3a1", peach="#fab387",
         yellow="#f9e2af", pink="#f5c2e7", teal="#94e2d5", red="#f38ba8")
L = dict(paper="#eff1f5", card="#e6e9ef", line="#ccd0da", text="#4c4f69", sub="#6c6f85", blue="#1e66f5",
         mauve="#8839ef", green="#40a02b", peach="#fe640b", red="#d20f39")
C = colors.HexColor
FW = 6.9 * inch   # frame width

st = {
    "h1": ParagraphStyle("h1", fontName="Body-XB", fontSize=24, leading=30, textColor=C(L["mauve"]), spaceAfter=10),
    "h2": ParagraphStyle("h2", fontName="Body-B", fontSize=15, leading=20, textColor=C(L["blue"]), spaceBefore=12, spaceAfter=6),
    "p": ParagraphStyle("p", fontName="Body", fontSize=11, leading=16, textColor=C(L["text"]), spaceAfter=7),
    "li": ParagraphStyle("li", fontName="Body", fontSize=11, leading=15.5, textColor=C(L["text"]), leftIndent=16, bulletIndent=4, spaceAfter=3),
    "cell": ParagraphStyle("cell", fontName="Body", fontSize=9.5, leading=12.5, textColor=C(L["text"])),
    "key": ParagraphStyle("key", fontName="Mono-B", fontSize=9.5, leading=12.5, textColor=C(L["mauve"])),
    "code": ParagraphStyle("code", fontName="Mono", fontSize=9.5, leading=13, textColor=C(M["text"])),
    "cap": ParagraphStyle("cap", fontName="Body-I", fontSize=9.5, leading=13, textColor=C(L["sub"]), alignment=TA_CENTER, spaceAfter=10),
    "note": ParagraphStyle("note", fontName="Body", fontSize=10.5, leading=15, textColor=C(L["text"])),
}

def md(s):
    """tiny markdown → reportlab markup: `code`, **bold**, [module] tags"""
    s = s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    s = re.sub(r"`([^`]+)`", lambda m: f'<font name="Mono-B" color="{L["mauve"]}">{m.group(1)}</font>', s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<b>\1</b>", s)
    s = re.sub(r"\[([a-z-]+)\]", lambda m: f'<font color="{L["green"]}" size="8.5">[{m.group(1)}]</font>', s)
    return s

def P(t, s="p"): return Paragraph(md(t), st[s])
def bullets(items): return [Paragraph(md(i), st["li"], bulletText="•") for i in items]

def code(lines):
    t = Table([[Paragraph(l.replace("&", "&amp;").replace("<", "&lt;").replace(" ", "&nbsp;") or "&nbsp;", st["code"])] for l in lines],
              colWidths=[FW])
    t.setStyle(TableStyle([("BACKGROUND", (0, 0), (-1, -1), C(M["base"])), ("LEFTPADDING", (0, 0), (-1, -1), 12),
                           ("TOPPADDING", (0, 0), (-1, -1), 1), ("BOTTOMPADDING", (0, 0), (-1, -1), 1),
                           ("TOPPADDING", (0, 0), (-1, 0), 9), ("BOTTOMPADDING", (0, -1), (-1, -1), 9),
                           ("LINEBEFORE", (0, 0), (0, -1), 3, C(M["blue"]))]))
    return KeepTogether([t, Spacer(1, 8)])

def note(text, color=L["blue"]):
    t = Table([[Paragraph(md(text), st["note"])]], colWidths=[FW])
    t.setStyle(TableStyle([("BACKGROUND", (0, 0), (-1, -1), C(L["card"])), ("LINEBEFORE", (0, 0), (0, -1), 3, C(color)),
                           ("LEFTPADDING", (0, 0), (-1, -1), 12), ("RIGHTPADDING", (0, 0), (-1, -1), 12),
                           ("TOPPADDING", (0, 0), (-1, -1), 8), ("BOTTOMPADDING", (0, 0), (-1, -1), 8)]))
    return KeepTogether([t, Spacer(1, 8)])

def table(rows, widths, head=None, keycol=True, extra=()):
    data = []
    if head: data.append([Paragraph(f'<font color="{M["base"]}"><b>{h}</b></font>', st["cell"]) for h in head])
    for r in rows:
        data.append([Paragraph(md(c), st["key"] if (keycol and i == 0) else st["cell"]) for i, c in enumerate(r)])
    t = Table(data, colWidths=widths, repeatRows=1 if head else 0)
    style = [("VALIGN", (0, 0), (-1, -1), "TOP"), ("LEFTPADDING", (0, 0), (-1, -1), 6), ("RIGHTPADDING", (0, 0), (-1, -1), 6),
             ("TOPPADDING", (0, 0), (-1, -1), 4), ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
             ("LINEBELOW", (0, 0), (-1, -1), 0.5, C(L["line"]))]
    if head: style.append(("BACKGROUND", (0, 0), (-1, 0), C(L["blue"])))
    for i in range(1 if head else 0, len(data)):
        if (i % 2 == 0) == bool(head): style.append(("BACKGROUND", (0, i), (-1, i), C(L["card"])))
    t.setStyle(TableStyle(style + list(extra)))
    return t

# ── markdown table parsing ──────────────────────────────────────────────────
def split_row(line):
    cells, buf, tick, s, i = [], "", False, line.strip().strip("|"), 0
    while i < len(s):
        ch = s[i]
        if ch == "\\" and i + 1 < len(s) and s[i + 1] == "|": buf += "|"; i += 2; continue
        if ch == "`": tick = not tick
        if ch == "|" and not tick: cells.append(buf.strip()); buf = ""
        else: buf += ch
        i += 1
    return cells + [buf.strip()]

def tables_under(path, heading):
    """{subheading: [rows]} for every table below `heading` (## or ###) until the next heading of the same level."""
    lvl = heading.split(" ")[0]; out, cur, on, hdr = {}, None, False, False
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if line.startswith("#"):
            hl = line.split(" ")[0]
            if line.strip() == heading: on, cur = True, heading; continue
            if on and len(hl) <= len(lvl): break
            if on: cur = line.lstrip("#").strip(); hdr = False; continue
        if on and line.startswith("|"):
            if re.match(r"\|\s*:?-", line): continue
            if not hdr: hdr = True; continue        # skip header row
            out.setdefault(cur, []).append(split_row(line))
        elif on and not line.startswith("|"):
            hdr = False if line.strip() == "" else hdr
    return out

CL, SP = os.path.join(REPO, "CLAUDE.md"), os.path.join(REPO, "SPEC.md")
one = lambda path, h: next(iter(tables_under(path, h).values()))
KEYS = tables_under(CL, "## Keybindings")
PALETTE = one(CL, "## Palette (Catppuccin Mocha) — single source `theme/palette.toml`")
VALUES = one(CL, "## Config values")
MODULES = one(CL, "## Optional modules (`modules/<name>.sh`, each install/remove clean)")
FACTS = one(CL, "## Machine facts (verified 2026-12-02)")
COMPONENTS = one(SP, "## 2. Step 2: Desktop components (\"extensions\")")

def section_code(path, heading):
    lines, on, inside = [], False, False
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if line.strip() == heading: on = True; continue
        if on and line.startswith("## "): break
        if on and line.startswith("```"):
            if inside: break
            inside = True; continue
        if on and inside: lines.append(line)
    return lines

# ── diagrams ────────────────────────────────────────────────────────────────
def displays_diagram():
    d = Drawing(FW, 2.3 * inch)
    mw, mh, gap, y0 = 3.3 * inch, 1.39 * inch, 0.3 * inch, 0.45 * inch   # 2560x1080 ≈ 2.37:1
    for n, (name, ws) in enumerate([("Display 1 · DP-3 · 0,0 (primary)", "1–5"), ("Display 2 · DP-2 · 2560,0", "6–10")]):
        x = n * (mw + gap)
        d.add(Rect(x, y0, mw, mh, rx=8, ry=8, fillColor=C(M["crust"]), strokeColor=C(M["s1"]), strokeWidth=1.5))
        d.add(Rect(x + 6, y0 + mh - 16, mw - 12, 10, rx=5, ry=5, fillColor=C(M["mantle"]), strokeColor=C(M["blue"]), strokeWidth=0.6))
        qx, qy, qw, qh = x + 8, y0 + 6, (mw - 22) / 2, (mh - 30) / 2
        for (cx, cy, lab) in [(0, 1, "1"), (1, 1, "2"), (1, 0, "3"), (0, 0, "4")]:
            rx, ry = qx + cx * (qw + 6), qy + cy * (qh + 6)
            d.add(Rect(rx, ry, qw, qh, rx=5, ry=5, fillColor=C(M["base"]), strokeColor=C(M["blue"] if lab == "1" else M["s1"]),
                       strokeWidth=1, strokeDashArray=None if lab == "1" else [3, 2]))
            d.add(String(rx + qw / 2, ry + qh / 2 - 4, f"Ctrl+Alt+{lab}", fontName="Mono-B", fontSize=9,
                         fillColor=C(M["blue"]), textAnchor="middle"))
        d.add(String(x + mw / 2, y0 - 15, name, fontName="Body-B", fontSize=9.5, fillColor=C(L["text"]), textAnchor="middle"))
        d.add(String(x + mw / 2, y0 - 28, f"workspaces {ws}  ·  Ctrl+Shift+{n + 1} sends a window here",
                     fontName="Body", fontSize=8.5, fillColor=C(L["sub"]), textAnchor="middle"))
        d.add(String(x + mw / 2, y0 + mh + 6, "2560 × 1080 @ 60 Hz", fontName="Mono", fontSize=8, fillColor=C(L["sub"]), textAnchor="middle"))
    return d

def waybar_diagram():
    d = Drawing(FW, 0.95 * inch)
    d.add(Rect(0, 0, FW, 0.95 * inch, rx=8, ry=8, fillColor=C(M["crust"]), strokeColor=None))
    y, h = 0.27 * inch, 0.42 * inch
    def island(x, w, items):
        d.add(Rect(x, y, w, h, rx=10, ry=10, fillColor=C(M["mantle"]), strokeColor=C(M["blue"]), strokeWidth=0.7))
        cx = x + 10
        for kind, text in items:
            if kind in ("tile", "caps"):
                fill, fg = (M["s1"], M["blue"]) if kind == "tile" else (M["red"], M["crust"])
                tw = pdfmetrics.stringWidth(text, "Body-B", 9) + 14
                d.add(Rect(cx, y + 8, tw, h - 16, rx=6, ry=6, fillColor=C(fill), strokeColor=None))
                d.add(String(cx + tw / 2, y + h / 2 - 3.5, text, fontName="Body-B", fontSize=9, fillColor=C(fg), textAnchor="middle"))
                cx += tw + 5
            elif kind == "pill":
                act = text == "1"
                d.add(Rect(cx, y + 8, 22, h - 16, rx=6, ry=6, fillColor=C(M["blue"] if act else M["s1"]), strokeColor=None))
                d.add(String(cx + 11, y + h / 2 - 3.5, text, fontName="Mono-B", fontSize=9,
                             fillColor=C(M["crust"] if act else M["text"]), textAnchor="middle"))
                cx += 27
            else:
                col = M["blue"] if kind == "logo" else M["text"]
                d.add(String(cx, y + h / 2 - 3.5, text, fontName="Body-B" if kind == "logo" else "Body", fontSize=9.5, fillColor=C(col)))
                cx += pdfmetrics.stringWidth(text, "Body-B", 9.5) + 12
    island(6, 2.95 * inch, [("logo", "KWK"), ("tile", "Tile"), ("pill", "1"), ("pill", "2"), ("pill", "3"), ("caps", "CAPS")])
    island(3.1 * inch, 1.15 * inch, [("t", "Wed 07:42")])
    island(FW - 2.5 * inch - 6, 2.5 * inch, [("t", "cpu 9%"), ("t", "ram 31%"), ("t", "vol"), ("t", "bell")])
    d.add(String(FW / 2, 6, "height 40 · margin 6 · radius 14 · mantle α0.88 · 1px blue α0.40 border · on both displays",
                 fontName="Body", fontSize=8, fillColor=C(M["sub"]), textAnchor="middle"))
    return d

# ── page decoration ─────────────────────────────────────────────────────────
W, H = letter
def cover(c, doc):
    c.saveState()
    c.setFillColor(C(M["crust"])); c.rect(0, 0, W, H, fill=1, stroke=0)
    wp = os.path.expanduser("~/Pictures/Wallpapers/kwk-glyphs-2560x1080.png")
    bh = W * 1080 / 2560
    if os.path.exists(wp): c.drawImage(wp, 0, H - bh - 0.9 * inch, width=W, height=bh)
    icon = os.path.join(RICE, "kwk-icon.png")
    y = H - bh - 1.75 * inch
    if os.path.exists(icon): c.drawImage(icon, W - 1.9 * inch, y - 0.45 * inch, 1.1 * inch, 1.1 * inch, mask="auto")
    c.setFillColor(C(M["blue"])); c.setFont("Body-XB", 40); c.drawString(0.8 * inch, y, "KWK Hyprland")
    c.setFillColor(C(M["mauve"])); c.setFont("Body-B", 20); c.drawString(0.8 * inch, y - 0.5 * inch, "Setup overview & shortcut reference")
    c.setFillColor(C(M["sub"])); c.setFont("Body", 13)
    for i, line in enumerate(["Components · plugins · configuration values · every shortcut",
                              "Catppuccin Mocha · blue accent · JetBrains Mono Nerd Font 14"]):
        c.drawString(0.8 * inch, y - 1.05 * inch - i * 0.3 * inch, line)
    for i, k in enumerate(["blue", "lav", "mauve", "pink", "peach", "yellow", "green", "teal"]):
        c.setFillColor(C(M[k])); c.roundRect(0.8 * inch + i * 0.42 * inch, 1.35 * inch, 0.32 * inch, 0.32 * inch, 5, fill=1, stroke=0)
    c.setFillColor(C(M["sub"])); c.setFont("Body", 10)
    c.drawString(0.8 * inch, 0.9 * inch, "Kode With Kevin  ·  EndeavourOS + Hyprland 0.57 (Lua config)  ·  ~/Projects/HyprlandSetup")
    c.restoreState()

def page(c, doc):
    c.saveState()
    c.setFillColor(C(L["paper"])); c.rect(0, 0, W, H, fill=1, stroke=0)
    c.setFillColor(C(M["base"])); c.rect(0, H - 0.55 * inch, W, 0.55 * inch, fill=1, stroke=0)
    c.setFillColor(C(M["blue"])); c.rect(0, H - 0.58 * inch, W, 0.03 * inch, fill=1, stroke=0)
    c.setFont("Body-B", 10.5); c.setFillColor(C(M["blue"])); c.drawString(0.75 * inch, H - 0.35 * inch, "KWK Hyprland")
    c.setFont("Body", 10); c.setFillColor(C(M["sub"])); c.drawString(1.95 * inch, H - 0.35 * inch, "·  setup overview")
    c.setFont("Body", 9.5); c.setFillColor(C(L["sub"])); c.drawCentredString(W / 2, 0.45 * inch, str(doc.page))
    c.restoreState()

def page_end(c, doc):   # runs after the page's flowables, so `section` is the one on this page
    c.saveState(); c.setFont("Body", 10); c.setFillColor(C(M["mauve"]))
    c.drawRightString(W - 0.75 * inch, H - 0.35 * inch, getattr(doc, "section", "")); c.restoreState()

class Doc(BaseDocTemplate):
    def afterFlowable(self, f):
        if isinstance(f, Paragraph) and f.style.name == "h1": self.section = f.getPlainText()

doc = Doc(OUT, pagesize=letter, title="KWK Hyprland — Setup Overview", author="Kode With Kevin",
          leftMargin=0.8 * inch, rightMargin=0.8 * inch, topMargin=0.9 * inch, bottomMargin=0.8 * inch)
fr = Frame(doc.leftMargin, doc.bottomMargin, doc.width, doc.height, id="f")
doc.addPageTemplates([PageTemplate("cover", [fr], onPage=cover), PageTemplate("body", [fr], onPage=page, onPageEnd=page_end)])

# ── content ─────────────────────────────────────────────────────────────────
S = [NextPageTemplate("body"), PageBreak()]

S += [P("At a glance", "h1"),
      P("A full Hyprland desktop next to the KWK GNOME rice. Pick **Hyprland (uwsm-managed)** at the GDM login "
        "screen; GNOME stays exactly as it is. Everything is installed and themed by the scripts in "
        "`~/Projects/HyprlandSetup`, which are safe to re-run (a failed module never blocks the rest) and back up anything they replace.")]
S += [note("**Status:** the install scripts implement this design (spec v5, 2026-12-03) and pass offline validation; "
           "run `./install.sh --all` to install. Once inside Hyprland, `hyprctl configerrors` and `Super+/` reflect the live config.", L["peach"])]
S += [P("This machine", "h2"), table(FACTS, [1.4 * inch, 5.5 * inch])]
S += [P("What you get", "h2")] + bullets([
    "**Super+Space** app menu, **Super+T** terminal, **Super+B** browser, **Super+E** files.",
    "**Ctrl+Alt+1–4** snaps a window to a corner; **Ctrl+Shift+1/2** throws it to the other display.",
    "**Super+Shift+Space** switches the whole workspace between tiling and floating; **Super+V** floats just one window; "
    "**Super+Ctrl+Space** jumps between tiled and floating windows.",
    "Bar indicators for the workspace's **Tile / Float** mode and a red **CAPS** pill while Caps Lock is on.",
    "Bouncy pop-in window animations and a soft blue glow on the focused window.",
    "A floating **islands** top bar on both displays, the KWK wallpapers, a lock screen and a notification center.",
    "Workspace overview, Alt+Tab, a dock, dev-project launcher, desktop widgets, a rotating KWK border and focus mode.",
    "Catppuccin Mocha everywhere: windows, bar, menus, lock screen, GTK and Qt apps."])
S += [KeepTogether([P("Your two displays", "h2"), displays_diagram(),
      Paragraph("Corner snaps use the usable area of the window's current display (bar and gaps excluded). "
                "Press the same Ctrl+Alt key again to put the window back in the tiling layout.", st["cap"])])]

S += [PageBreak(), P("Components & extensions", "h1"),
      P("Hyprland is a bare compositor, so each part of a desktop is a separate program. These are installed by default "
        "and map onto the GNOME extensions you use today.")]
S += [table([[r[0], r[1], r[2], r[3]] for r in COMPONENTS], [1.35 * inch, 1.6 * inch, 1.25 * inch, 2.7 * inch],
            head=["Role", "Program", "Replaces", "Why"], keycol=False)]
S += [CondPageBreak(2.5 * inch), P("Optional modules (selected)", "h2"),
      P("Each lives in `modules/<name>.sh` and can be added or removed later with `./install.sh --choose`. "
        "Shortcuts tagged with a green module name only exist when that module is installed.")]
S += [table(MODULES, [1.25 * inch, 5.65 * inch], head=["Module", "What it does"])]
S += [note("**About plugins:** the workspace overview is **Hyprspace**, the only compiled Hyprland plugin (hyprexpo was "
           "removed upstream in 2026). It's built with `hyprpm` from inside Hyprland and must be rebuilt after each Hyprland "
           "update: a pacman hook reminds you to run `hyprpm update`, and if the plugin can't load you get a notification "
           "instead of a broken login.", L["mauve"])]

S += [PageBreak(), P("Configuration", "h1"),
      P("Config is Lua (`~/.config/hypr/hyprland.lua`, Hyprland 0.57+) split into `monitors`, `env`, `colors`, `look`, "
        "`binds`, `rules` and `autostart` files, all symlinked from the repo.")]
S += [P("Top bar layout", "h2"), waybar_diagram(), Spacer(1, 6)]
sw = [("BACKGROUND", (0, i + 1), (0, i + 1), C(re.search(r"#[0-9a-f]{6}", r[1]).group(0))) for i, r in enumerate(PALETTE)]
S += [KeepTogether([P("Palette: Catppuccin Mocha", "h2"),
      table([[""] + r for r in PALETTE], [0.35 * inch, 1.2 * inch, 1.75 * inch, 3.6 * inch],
            head=["", "Token", "Hex", "Used for"], keycol=False, extra=sw)])]
S += [P("Settings and values", "h2"),
      table(VALUES, [1.0 * inch, 2.1 * inch, 3.8 * inch], head=["Area", "Setting", "Value"], keycol=False)]
S += [KeepTogether([P("Session environment (NVIDIA RTX 5060)", "h2"),
      code(["LIBVA_DRIVER_NAME=nvidia            __GLX_VENDOR_LIBRARY_NAME=nvidia",
            "GBM_BACKEND=nvidia-drm              NVD_BACKEND=direct",
            "ELECTRON_OZONE_PLATFORM_HINT=auto   QT_QPA_PLATFORMTHEME=qt6ct",
            "XCURSOR_THEME=HYPRCURSOR_THEME=catppuccin-mocha-blue-cursors   size 32"]),
      P("The driver's `nvidia_drm.modeset` must be on (`Y`); preflight checks it and only changes it with your OK.")])]

S += [CondPageBreak(4 * inch), P("Keyboard shortcuts", "h1"),
      P("`Super` is the Windows key. Press `Super+/` any time for a searchable list of these.")]
for name, rows in KEYS.items():
    S += [CondPageBreak(1.6 * inch), P(name, "h2"),
          table(rows, [1.75 * inch, 2.35 * inch, 2.8 * inch], head=["Keys", "Action", "Command"])]

S += [CondPageBreak(3.5 * inch), P("Install, files & rescue", "h1"), P("Install", "h2"),
      code(["cd ~/Projects/HyprlandSetup",
            "./install.sh --all          # 00-preflight → 04-theme + selected modules",
            "./install.sh --choose       # tick optional modules in a checklist",
            "./install.sh --only 03      # re-run one step (e.g. after editing config/)",
            "./install.sh --dry-run      # print every command, change nothing",
            "# then log out → pick 'Hyprland (uwsm-managed)' at the GDM login screen"]),
      KeepTogether([P("Packages", "h2"), code(section_code(CL, "## Packages"))]),
      KeepTogether([P("Files", "h2"), code(section_code(CL, "## Layout"))]),
      P("If something breaks", "h2"),
      table([["Pick GNOME at GDM", "GNOME is untouched and always works"],
             ["`kwk-hypr-rescue`", "From a TTY (Ctrl+Alt+F3): restore the latest backup of ~/.config"],
             ["`kwk-hypr-rescue --stock`", "Write Hyprland's stock example config"],
             ["`hyprctl configerrors`", "Shows exactly which config line is wrong"],
             ["`snapper -c home list`", "Roll back from the pre-KWK-hyprland snapshot (or btrfs-assistant)"]],
            [2.1 * inch, 4.8 * inch], keycol=False),
      Spacer(1, 10),
      note("This PDF is generated: `python3 docs/mkoverview.py`. Tables come from `CLAUDE.md` and `SPEC.md`, so edit those, "
           "then rebuild.")]

doc.build(S)
print(OUT)
