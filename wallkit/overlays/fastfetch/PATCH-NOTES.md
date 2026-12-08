# fastfetch overlay — patch plan (applied by install.sh, idempotently)
# Generated 2026-12-08 against the live ~/.config/fastfetch/config.jsonc
# (fastfetch 2.x, pure-JSON file — no comments in the live copy).

## Change 1 — palette via ANSI colour names
Every literal `"keyColor": "#5277C3"` (11 modules: OS, nix, nixos-version,
channel, kernel, hyprctl, terminal, packages, git HEAD, wmtheme, terminalfont)
became `"keyColor": "blue"`. Also the builtin-logo `"color": {"1": "#5277C3"}`
became `{"1": "blue"}`.

Why: fastfetch ANSI colour names resolve against the TERMINAL's live palette.
pywal16 sends OSC 4/10/11 sequences on every wallpaper change, so the whole
fetch recolours itself on the next invocation — no template regeneration, no
reload, nothing to watch. `"green"` and `"magenta"` were already ANSI names
and are left alone.

The literal hexes are NOT wrong — they just freeze one palette. If you ever
want exact-hex keys again, a pywal template
(`~/.config/wal/templates/config.jsonc` rendered to `~/.cache/wal/config.jsonc`,
symlinked into `~/.config/fastfetch/`) is the regenerating alternative; ANSI
names are the zero-maintenance one.

## Change 2 — logo: the character cutout
    "logo": { "type": "kitty", "source": "~/.cache/wallfx/current-cutout.png",
              "width": 32, "preserveAspectRatio": true,
              "padding": { "top": 2, "right": 10, "left": 2 } }

- `~/.cache/wallfx/current-cutout.png` is written by `wallkit-cutout` after
  every wallpaper change that has a character (the BiRefNet mask wallfx
  already computed is reused — zero extra inference). A contagion wallpaper
  clears it.
- Fallback (cutout absent): the stock builtin block is written instead —
      "logo": { "type": "builtin", "source": "NixOS",
                "color": { "1": "blue" },
                "padding": { "top": 2, "right": 10, "left": 2 } }
- WHO decides: install.sh picks the block by looking for an existing cutout at
  install time; wallkit-set re-makes the same decision after every wallpaper
  change (so the logo follows the wallpaper kind forever after).
- The committed overlays/fastfetch/config.jsonc is the WITH-cutout variant.

## How the patch is applied (install.sh)
1. Back up the live config: `~/.config/fastfetch/config.jsonc.bak.wallkit-<date>`
   (fresh timestamped copy on every run — the earliest one holds the
   pre-wallkit original).
2. Parse the live JSON with python3 (tolerant of a future JSONC), apply
   change 1 (hex → ANSI name) and change 2 (logo block by cutout existence),
   write back atomically (`config.jsonc.wallkit.tmp` → `os.replace`).
3. Idempotent: running it again converges to the same file; the backup is
   only taken once (the `.bak.wallkit-` file is never overwritten).
