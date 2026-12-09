# wallkit — wallpaper-driven theming for Omarchy-style Hyprland

One wallpaper change re-themes the whole desktop: the terminals (live, via
OSC sequences), the omarchy theme engine (kitty, foot, ghostty, alacritty,
hyprland borders, GTK mode, zen, obsidian, the quickshell bar), the vicinae
launcher, fastfetch (palette AND logo) — and the change itself is drawn by a
shader transition, not by the wallpaper daemon.

Built for jackz's nixarchy machine (NixOS base, Omarchy quattro userland,
Hyprland 0.56 Lua config). The transition engine and map generator come from
[pocket-dots](https://github.com/diegoMalagrida/pocket-dots) (GPL-3.0) —
see LICENSE-AND-PROVENANCE.md — stripped to what this machine needs.

## Architecture

```
                        Super+Shift+W  (global, quickshell:wallpaper)
                                     │
                                     ▼
                      ┌──────────────────────────────┐
                      │  quickshell/wallfx instance  │   ~/.config/quickshell/wallfx
                      │  WallpaperPicker.qml         │──► wall-thumbs.sh  (~/.cache/wallpaper-thumbs)
                      │  (coverflow over thumbs)     │──► wallfx warm     (cut-outs while you browse)
                      └──────────────┬───────────────┘
                                     │ apply = wallkit-set <image>
                                     ▼
┌────────────────────────── ~/.local/bin/wallkit-set ──────────────────────────┐
│  1. wallfx elige IMG          contagion map, or the character's outline map  │
│       │                      (BiRefNet cut-out, venv ~/.local/share/wallfx, │
│       │                       cache ~/.cache/wallfx/perfil/<key>*)           │
│  2. wal -i IMG -n -q -s -t    pywal16 palette; -n: do NOT set the wallpaper  │
│       │                       → ~/.cache/wal/colors.json + templates +      │
│       │                         OSC sequences to every open terminal        │
│  3. wallkit-palette           colors.json → ~/.config/omarchy/themes/        │
│       │                       wallkit/colors.toml (+ rendered obsidian.css) │
│  4. omarchy-theme-set wallkit  THE ENGINE: renders kitty.conf (from          │
│       │                       kitty.conf.tpl), hyprland borders, shell IPC, │
│       │                       foot/ghostty/alacritty, terminal SIGUSR1s,    │
│       │                       hooks → zen (omazen) + obsidian sync          │
│  5. vicinae theme set         ~/.cache/wal/vicinae.toml (wal template) →     │
│       │                       ~/.local/share/vicinae/themes/wallkit.toml;   │
│       │                       theme dir + settings.json are hot-watched    │
│  6. wallkit-cutout            → ~/.cache/wallfx/current-cutout.png (mask     │
│       │                       reuse, no re-inference) → fastfetch logo;     │
│       │                         contagion wallpapers clear it (→ NixOS art) │
│  7. quickshell -p .../wallfx  ipc call wallfx play OLD NEW kind map line     │
│       │                        the shell DRAWS the transition and swaps     │
│       │                        awww underneath (transition-type none)       │
│  8. fallback                  awww img IMG --transition-type fade            │
└──────────────────────────────────────────────────────────────────────────────┘
                                     │
        ┌────────────────┬───────────┼───────────────┬──────────────────┐
        ▼                ▼           ▼               ▼                  ▼
   terminals        kitty conf   hyprland       zen + obsidian      vicinae
   (OSC, live)   (engine-render) borders (lua)  (zen-omarchy.css.tpl,  (hot-watched
                                                omarchy-theme-set-      theme dir)
                                                  obsidian)                  │
                                                                             ▼
                                                                     fastfetch (ANSI
                                                                     palette + cutout
                                                                     logo, next run)
```

The awww daemon itself is started once at login by
`~/.local/bin/wallkit-awwwd-start.sh` (from `hypr/wallkit.lua`); it also
guarantees a first-boot wallpaper (see its header for the black-screen bug it
guards against).

## Install

```bash
# packages — nixarchy route 2, then rebuild (needs the user's sudo):
nixarchy-pkg-add awww python313Packages.pywal16
nixarchy-apply
# NOTE: the default `pywal16` attr fails to build on this nixpkgs snapshot
# (makeWrapper arg error); the python313Packages variant builds clean, and
# `apps.nix` has already been pointed at it. Until the rebuild happens, the
# test symlinks in ~/.local/bin (awww, awww-daemon, wal) cover both binaries.

# the cut-out stack (optional; ~1 GB, needs uv; without it every wallpaper
# gets the contagion transition — still fully functional):
wallkit-setup-wallfx.sh

# everything else:
cd ~/dotfiles/wallkit && ./install.sh
```

`install.sh` is idempotent: scripts/shell/templates are overwritten (they are
ours), live configs (fastfetch, vicinae) are backed up once as
`*.bak.wallkit-<date>` and then patched idempotently, wallpapers are copied
without ever overwriting, and the user-curated `~/.config/wallfx/sin-perfil`
blacklist is only created if absent.

Then wire Hyprland once (see install.sh output):

```lua
-- ~/.config/hypr/hyprland.lua, next to the other requires:
require("hypr.wallkit")
```

after copying `wallkit/hypr/wallkit.lua` to `~/.config/hypr/wallkit.lua`.

## Keybinds

| Keys | Action | Where |
|---|---|---|
| `SUPER + ALT + W` | wallpaper picker (`global, quickshell:wallpaper`) | `hypr/wallkit.lua` |
| `SUPER + ALT + T` | cycle to the next theme (`wallkit-theme-next` → full retheme pipeline) | `hypr/wallkit.lua` |
| `SUPER + ALT + R` | remove a theme (pick + confirm menu, `omarchy-theme-remove`) | `hypr/wallkit.lua` |
| inside the picker | ←/→ navigate · Enter apply · Esc close · wheel scroll | `WallpaperPicker.qml` |

`SUPER + ALT + W` because `SUPER + SHIFT + W` is already WeChat's on this
machine (`hypr/bindings.lua` gave it that deliberately; Omawrite lives on
`SUPER+SHIFT+CTRL+W`). The dispatcher name `quickshell:wallpaper` is fixed by
quickshell's `GlobalShortcut { name: "wallpaper" }` — only the key combo is
ours to choose.

NOTE: this build's Hyprland does NOT re-execute the Lua config on
`hyprctl reload` (verified 2026-12-09 — new binds silently don't register
and removed binds stay live until a full restart). New/changed binds need a
full Hyprland restart or re-login to take effect; `hl.bind` commands must be
dispatchers (`hl.dsp.exec_cmd(...)`), not raw strings.

## kitty: what wallkit does NOT touch, and why

`~/.config/kitty/kitty.conf` line 1 already reads:

```
include ~/.local/state/omarchy/current/theme/kitty.conf
```

The omarchy theme engine renders that file from the theme's `colors.toml`
via `$OMARCHY_PATH/default/themed/kitty.conf.tpl` (verified:
`omarchy-theme-set-templates` → `omarchy-theme-color --all` derives
`selection_foreground`, `color0..15`, etc.). Since wallkit-set's whole point
is to generate that `colors.toml` and call `omarchy-theme-set`, **kitty needs
no pywal include at all** — adding `include ~/.cache/wal/colors-kitty.conf`
would put TWO palettes in the chain, with the later include silently winning
and the omarchy theme switcher fighting pywal for the same keys.

Running kitty windows are recoloured by:
1. pywal16's OSC sequences (instant), and
2. omarchy-theme-set's `omarchy-restart-terminal` (SIGUSR1 → full reload with
   the engine-rendered palette). kitty ≥ 0.36 would also pick the file change
   up on its own (`auto_reload_config`).

Ordering note if you ever add colour lines to kitty.conf: put them BEFORE the
line-1 include (later definitions win in kitty; the include must stay last
word on colours, which line 1 does NOT give it — if you add colours after it,
they beat the theme. Keep line 1 as-is and add nothing below it).

## fastfetch

`overlays/fastfetch/config.jsonc` is the patched config; the full patch plan
(what changed, why, and the exact apply steps) is in
`overlays/fastfetch/PATCH-NOTES.md`. Short version:

- palette: every literal `#5277C3` → ANSI name `blue`; fastfetch resolves ANSI
  names against the terminal's live palette, so it follows wal's sequences
  with zero regeneration;
- logo: `type: kitty`, `source: ~/.cache/wallfx/current-cutout.png`, width 32
  — only when the cutout exists; otherwise the stock NixOS builtin block.
  install.sh decides at install time; `wallkit-set` re-decides after every
  wallpaper change (character wallpaper → cutout, contagion → NixOS art).

## zen + obsidian: nothing to do, on purpose

Both are covered by the omarchy engine from the SAME generated theme:

- **zen**: `~/.config/omarchy/themed/zen-omarchy.css.tpl` (user template,
  `{{ accent }}`/`{{ background }}`/`color-mix(...)` tokens) is rendered into
  `~/.local/state/omarchy/current/zen-omarchy.css` by
  `omarchy-theme-set-templates`, and the `theme-set.d` hook (`omazen sync`,
  `sync-zen-obsidian`) pushes it into the browser live. wallkit's generated
  `colors.toml` feeds it for free. Verified: the tpl exists on this machine
  and the hooks dir runs it on every theme-set.
- **obsidian**: `omarchy-theme-set-obsidian` copies
  `~/.local/state/omarchy/current/theme/obsidian.css` into every vault's
  `.obsidian/themes/Omarchy/theme.css`. wallkit-set renders that css into the
  wallkit theme dir on every run. (Obsidian applies theme changes when the
  theme is (re)selected; the theme-set hook handles the sync — no snippets
  needed, and do NOT also enable the pywal-snippet route: one mechanism, not
  two.)

## Theme packs

Third-party Omarchy anime theme packs feed the picker and
`omarchy-theme-list`; they are installed into
`~/.config/omarchy/themes/` and are intentionally NOT committed here
(keeps the repo lean — wallpapers + licences stay ours). Sources:

| Pack | Themes | Repo |
|---|---|---|
| Kagerou (影-*) | 7 | `qaxxorovxd/omarchy-themes` |
| Anime IPs (Frieren, CSM, JJK, HSR…) | 11 | `jasper-nan/omarchy-anime-themes` |
| jakesidequests | 132 | `xJaike/jakesidequests-omarchy-themes` (292MB — flaky on some networks) |
| singles (waifu, clawmarchy, 01, konbini, dandadan, berserk-1997, shinsekai, japan-night, your-name, naruto, primrose) | 1 each | see `bin/wallkit-install-themes.sh` |

One-shot install (fetches, unpacks, copies every dir with a
`colors.toml`):

```sh
wallkit-install-themes.sh
```

Then `omarchy-theme-list` / the SUPER+ALT+W picker see them, and any
theme switch flows through the usual pywal → apps retheme pipeline.

### NSFW wallpapers

`wallkit-search <query> --nsfw --count N` uses the wallhaven API with
purity 111. NSFW results need a FREE API key:

1. wallhaven.cc → settings → account → generate API key;
2. put it in `~/.config/wallkit/wallhaven.key` (gitignored) or
   `export WALLHAVEN_API_KEY=...`;
3. `wallkit-search "kagerou" --nsfw --count 20`.

Keyless, only `sketchy` (purity 010) results come back and booru sites
(konachan/danbooru) are Cloudflare-walled from most hosts — the key is
the only reliable route.

## Troubleshooting

**Every wallpaper gets the contagion transition (no character outline)**
That is the designed fallback, and it means one of: (a) the venv is missing →
`wallkit-setup-wallfx.sh`; (b) the model found no acceptable subject (cover outside
0.8 %–72 %, or unsure > 6 %) — fine; (c) the wallpaper is blacklisted → check
`~/.config/wallfx/sin-perfil` (one filename per line, `#` comments; the
installer only writes it if missing); (d) inference timed out — wallfx gives
up after 25 s rather than freeze the wallpaper change. First GPU run compiles
~40 s (cached in `~/.cache/wallfx/ov`); CPU inference is 8–11 s/image.

**rembg on GPU vs CPU** — the venv installs `onnxruntime-openvino` (Intel GPU,
~3 s) and falls back to plain CPU (8–11 s) automatically. On a machine with no
Intel iGPU this is just slower, not broken. Check with
`~/.local/share/wallfx/venv/bin/python -c "import onnxruntime as o; print(o.get_available_providers())"`.

**Transition didn't run; wallpaper just faded**
The 2.5 s watchdog in WallpaperFx.qml uncovered on purpose: the wallpaper must
change even if the effect cannot be shown. Causes: the wallfx quickshell
instance not running (`pgrep -af 'quickshell.*wallfx'`), the IPC call failing
(`quickshell -p ~/.config/quickshell/wallfx ipc call wallfx state`), or the
maps not loading. The state machine is idle → loading → run → held → fadeout;
`ipc call wallfx stats` prints the last transition's fps.

**Picker bind does nothing**
`hyprctl globalshortcuts | grep wallpaper` — quickshell registers the shortcut
when the wallfx instance is up; the bind exists from `hyprctl reload`. If
Hyprland lists it under a different app id than `quickshell`, adjust the
dispatcher in `hypr/wallkit.lua` to match what `hyprctl globalshortcuts`
shows.

**Blur rule for vicinae seems inert**
`hyprctl layers | grep -i vicinae` while the launcher is open; put the exact
namespace it prints into the `match` in `hypr/wallkit.lua`. Also remember
`launcher_window.opacity` must be < 1 for blur to be visible at all (wallkit
sets 0.92).

**Wallpaper black after a fresh install**
`wallkit-awwwd-start.sh` should have set one; if not, check it ran
(`journalctl --user -b | grep awww` or run it by hand) and that
`~/Pictures/wallpapers` has at least one image.

**fastfetch shows a broken image box**
`~/.cache/wallfx/current-cutout.png` is stale/absent but the config still
points at it — `wallkit-cutout <current-wallpaper>` regenerates, or
`wallkit-set` on any wallpaper re-decides the logo block.

## File map

| Path | Role |
|---|---|
| `bin/wallkit-set` | the orchestrator (the ONLY wallpaper entry point) |
| `bin/wallkit-palette` | colors.json → omarchy colors.toml |
| `bin/wallkit-cutout` | fastfetch's cutout from wallfx's cached mask |
| `bin/wallkit-awwwd-start.sh` | awww daemon + first-boot guarantee |
| `bin/wallfx` | map generator (from pocket-dots, verbatim) |
| `bin/wall-thumbs.sh` | picker thumbnails (from pocket-dots, verbatim) |
| `quickshell/` | the wallfx shell (Fx + picker + Colors + shaders) |
| `hypr/wallkit.lua` | Hyprland integration module |
| `wal/templates/vicinae.toml` | pywal → vicinae theme template |
| `overlays/fastfetch/` | patched config + patch plan |
| `overlays/vicinae/settings-merge.json` | settings.json merge snippet |
| `config/wallfx/sin-perfil` | contagion blacklist (installed only if absent) |
| `wallpapers/anime/` + `WALLPAPERS.md` | 40 Kagerou wallpapers + provenance |
| `plan/sync-from-system-update.md` | proposed (unapplied) dotfiles sync update |
| `LICENSE-AND-PROVENANCE.md` | licences, what came from where |
