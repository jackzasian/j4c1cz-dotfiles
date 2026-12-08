#!/usr/bin/env bash
# wallkit/install.sh — idempotent installer for the wallkit wallpaper engine.
#
# What it does (every step converges; re-running is always safe):
#   1. copies bin/* -> ~/.local/bin/          (overwrite ok — these are ours)
#   2. copies quickshell/ -> ~/.config/quickshell/wallfx/
#   3. copies wal/templates/* -> ~/.config/wal/templates/
#   4. copies config/wallfx/sin-perfil -> ~/.config/wallfx/sin-perfil
#      (NEVER overwrites an existing one — it is user-curated)
#   5. patches fastfetch: ANSI palette + cutout logo (backup first)
#   6. merges overlays/vicinae/settings-merge.json into
#      ~/.config/vicinae/settings.json (backup first, imports preserved)
#   7. installs wallpapers/anime/ -> ~/Pictures/wallpapers (never overwrites)
#
# What it does NOT do:
#   * no package installs (nix/pacman). The orchestrator runs:
#       nix profile install nixpkgs#awww nixpkgs#pywal16
#     and sets up the wallfx venv with:  wallfx instalar  (needs uv; ~1 GB)
#   * no kitty.conf edits: line 1 already reads
#       include ~/.local/state/omarchy/current/theme/kitty.conf
#     and the omarchy theme engine renders kitty colours from the theme
#     wallkit-set generates (wallkit/colors.toml -> kitty.conf.tpl). Adding a
#     wal include would DUPLICATE the engine's palette — see README.md.
#   * no hyprland.lua edits: wire hypr/wallkit.lua in by hand (one line),
#     see the "Hyprland" section of the output below and README.md.
#   * nothing for zen / obsidian: the omarchy engine already covers both via
#     the generated theme (zen-omarchy.css.tpl + omarchy-theme-set-obsidian).
set -euo pipefail

WALLKIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_STAMP="$(date +%Y%m%d-%H%M%S)"

info()  { printf '\033[1;36mwallkit\033[0m %s\n' "$*"; }
warn()  { printf '\033[1;33mwallkit\033[0m %s\n' "$*"; }
die()   { printf '\033[1;31mwallkit\033[0m %s\n' "$*" >&2; exit 1; }
backup() { # backup <file> — once per target, ever
    local f="$1"
    [ -f "$f" ] || return 0
    local bak="${f}.bak.wallkit-${BACKUP_STAMP}"
    cp -p -- "$f" "$bak"
    info "  backup: $bak"
}

# ─── 1. scripts ──────────────────────────────────────────────────────────────
info "installing scripts to ~/.local/bin/"
mkdir -p "$HOME/.local/bin"
for f in "$WALLKIT"/bin/*; do
    install -m 755 -- "$f" "$HOME/.local/bin/$(basename "$f")"
done

# ─── 2. quickshell wallfx shell ──────────────────────────────────────────────
info "installing quickshell shell to ~/.config/quickshell/wallfx/"
mkdir -p "$HOME/.config/quickshell/wallfx/shaders"
for f in "$WALLKIT"/quickshell/*.qml "$WALLKIT"/quickshell/shaders/*; do
    case "$f" in
        */shaders/*) install -m 644 -- "$f" "$HOME/.config/quickshell/wallfx/shaders/$(basename "$f")" ;;
        *)           install -m 644 -- "$f" "$HOME/.config/quickshell/wallfx/$(basename "$f")" ;;
    esac
done

# ─── 3. pywal templates ──────────────────────────────────────────────────────
info "installing wal templates to ~/.config/wal/templates/"
mkdir -p "$HOME/.config/wal/templates"
for f in "$WALLKIT"/wal/templates/*; do
    install -m 644 -- "$f" "$HOME/.config/wal/templates/$(basename "$f")"
done

# ─── 4. wallfx config (sin-perfil blacklist) ────────────────────────────────
info "installing wallfx config to ~/.config/wallfx/"
mkdir -p "$HOME/.config/wallfx"
for f in "$WALLKIT"/config/wallfx/*; do
    tgt="$HOME/.config/wallfx/$(basename "$f")"
    if [ -e "$tgt" ]; then
        info "  keeping existing ~/.config/wallfx/$(basename "$f") (user-curated)"
    else
        install -m 644 -- "$f" "$tgt"
    fi
done

# ─── 5. fastfetch (patch plan in overlays/fastfetch/PATCH-NOTES.md) ─────────
FF="$HOME/.config/fastfetch/config.jsonc"
CUTOUT="$HOME/.cache/wallfx/current-cutout.png"
if [ -f "$FF" ] && command -v python3 >/dev/null 2>&1; then
    info "patching fastfetch config (ANSI palette + logo; backup taken first)"
    backup "$FF"
    python3 - "$FF" "$CUTOUT" <<'PYEOF'
import json, os, sys

path, cutout = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as f:
    raw = f.read()

# The live file is pure JSON today, but fastfetch accepts comments; strip
# // and /* */ OUTSIDE strings so a future commented config still parses.
def strip_jsonc(text):
    out, i, n, in_str, in_line, in_block = [], 0, len(text), False, False, False
    while i < n:
        c = text[i]
        if in_str:
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(text[i + 1]); i += 2; continue
            if c == '"':
                in_str = False
            i += 1
        elif in_line:
            if c == "\n":
                in_line = False; out.append(c)
            i += 1
        elif in_block:
            if c == "*" and i + 1 < n and text[i + 1] == "/":
                in_block = False; i += 2; continue
            i += 1
        else:
            if c == '"':
                in_str = True; out.append(c); i += 1
            elif c == "/" and i + 1 < n and text[i + 1] == "/":
                in_line = True; i += 2
            elif c == "/" and i + 1 < n and text[i + 1] == "*":
                in_block = True; i += 2
            else:
                out.append(c); i += 1
    return "".join(out)

cfg = json.loads(strip_jsonc(raw))

# Change 1: literal NixOS blue -> the ANSI name "blue", so the keys follow
# the terminal palette pywal16 repaints live (OSC sequences).
def recolor(node):
    if isinstance(node, dict):
        for k, v in list(node.items()):
            if k == "keyColor" and isinstance(v, str) and v.lower() == "#5277c3":
                node[k] = "blue"
            elif k == "color" and isinstance(v, dict):
                for ck, cv in v.items():
                    if isinstance(cv, str) and cv.lower() == "#5277c3":
                        v[ck] = "blue"
            else:
                recolor(v)
    elif isinstance(node, list):
        for v in node:
            recolor(v)
recolor(cfg)

# Change 2: the logo. Character cutout when it exists, distro art otherwise.
# (wallkit-set re-makes this decision after every wallpaper change.)
if os.path.exists(cutout):
    cfg["logo"] = {
        "type": "kitty", "source": "~/.cache/wallfx/current-cutout.png",
        "width": 32, "preserveAspectRatio": True,
        "padding": {"top": 2, "right": 10, "left": 2},
    }
else:
    cfg["logo"] = {
        "type": "builtin", "source": "NixOS", "color": {"1": "blue"},
        "padding": {"top": 2, "right": 10, "left": 2},
    }

tmp = path + ".wallkit.tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(cfg, f, indent=2, ensure_ascii=False)
    f.write("\n")
os.replace(tmp, path)
PYEOF
    info "  fastfetch patched (plan: overlays/fastfetch/PATCH-NOTES.md)"
else
    warn "  no $FF (or no python3) — fastfetch left alone"
fi

# ─── 6. vicinae settings merge ───────────────────────────────────────────────
VC="$HOME/.config/vicinae/settings.json"
MERGE="$WALLKIT/overlays/vicinae/settings-merge.json"
if [ -f "$VC" ] && [ -f "$MERGE" ] && command -v python3 >/dev/null 2>&1; then
    info "merging vicinae settings (theme wallkit, opacity 0.92, blur, rounding 12)"
    backup "$VC"
    python3 - "$VC" "$MERGE" <<'PYEOF'
import json, os, sys

path, merge_path = sys.argv[1], sys.argv[2]

def strip_jsonc(text):  # same tolerant reader as the fastfetch patch
    out, i, n, in_str, in_line, in_block = [], 0, len(text), False, False, False
    while i < n:
        c = text[i]
        if in_str:
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(text[i + 1]); i += 2; continue
            if c == '"':
                in_str = False
            i += 1
        elif in_line:
            if c == "\n":
                in_line = False; out.append(c)
            i += 1
        elif in_block:
            if c == "*" and i + 1 < n and text[i + 1] == "/":
                in_block = False; i += 2; continue
            i += 1
        else:
            if c == '"':
                in_str = True; out.append(c); i += 1
            elif c == "/" and i + 1 < n and text[i + 1] == "/":
                in_line = True; i += 2
            elif c == "/" and i + 1 < n and text[i + 1] == "*":
                in_block = True; i += 2
            else:
                out.append(c); i += 1
    return "".join(out)

with open(path, encoding="utf-8") as f:
    cfg = json.loads(strip_jsonc(f.read()))
with open(merge_path, encoding="utf-8") as f:
    overlay = json.loads(strip_jsonc(f.read()))
overlay.pop("_wallkit_comment", None)

def deep_merge(dst, src):
    """Overlay keys win; everything already in the live config survives.
    Comments are lost (vicinae rewrites this file itself, see its header) —
    that is expected and documented in overlays/vicinae/settings-merge.json."""
    for k, v in src.items():
        if isinstance(v, dict) and isinstance(dst.get(k), dict):
            deep_merge(dst[k], v)
        else:
            dst[k] = v
deep_merge(cfg, overlay)

tmp = path + ".wallkit.tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(cfg, f, indent=3, ensure_ascii=False)
    f.write("\n")
os.replace(tmp, path)
PYEOF
    # The theme file itself arrives with the first wallkit-set run; point the
    # active dark theme at it only if it already exists (idempotent either way).
    if [ -f "$HOME/.local/share/vicinae/themes/wallkit.toml" ] && command -v vicinae >/dev/null 2>&1; then
        vicinae theme set wallkit >/dev/null 2>&1 || true
    fi
    info "  vicinae merged (live settings hot-reload — no restart needed)"
else
    warn "  no $VC — vicinae merge skipped"
fi

# ─── 7. wallpapers into the picker's folder ─────────────────────────────────
WALLS="$HOME/Pictures/wallpapers"
if [ -d "$WALLKIT/wallpapers/anime" ]; then
    info "importing wallpapers into $WALLS (existing files never overwritten)"
    mkdir -p "$WALLS"
    n=0
    for f in "$WALLKIT"/wallpapers/anime/*; do
        tgt="$WALLS/$(basename "$f")"
        if [ -e "$tgt" ]; then continue; fi
        cp -n -- "$f" "$tgt" && n=$((n + 1))
    done
    info "  imported $n new wallpapers"
fi

# ─── report ──────────────────────────────────────────────────────────────────
cat <<EOF

Next steps (NOT done by this installer — deliberate):
  1. Packages (needs the user's sudo, nixarchy route 2):
       nixarchy-pkg-add awww python313Packages.pywal16   # already staged
       nixarchy-apply
     NOTE: the default `pywal16` attr fails to build on this nixpkgs snapshot;
     `~/.config/nixarchy/apps.nix` already points at the python313Packages
     variant. Test symlinks for awww/awww-daemon/wal sit in ~/.local/bin until
     then.
  2. Cut-out venv (optional; without it every wallpaper gets the contagion
     transition, which is still a complete experience):
       wallkit-setup-wallfx.sh     # needs uv, ~1 GB, first model download ~210 MB
  3. Hyprland wiring (one line in ~/.config/hypr/hyprland.lua, next to the
     other requires):
       require("hypr.wallkit")   # after copying wallkit/hypr/wallkit.lua there
     KEYBIND: the picker is on SUPER+ALT+W — SUPER+SHIFT+W stays WeChat's.
  4. First run:
       wallkit-set ~/Pictures/wallpapers/kagerou-mizu-lagoon--03-umbrella-torii.jpg
  5. Verify, in this order:
       hyprctl layers | grep -E 'wallfx|vicinae'   # layer namespaces for the rules
       hyprctl globalshortcuts | grep wallpaper    # the bind registered
       fastfetch                                    # logo + ANSI colours
EOF
