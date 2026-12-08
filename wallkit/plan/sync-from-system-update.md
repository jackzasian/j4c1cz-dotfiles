# Update plan — sync-from-system.sh (DO NOT APPLY, decision for the orchestrator)

`~/dotfiles/sync-from-system.sh` mirrors live `~/.config` into the repo
(CONFIG_DIRS list) and `~/.local/bin` wholesale. wallkit changes what should
be mirrored. Proposed diff, with reasons; nothing has been applied.

## 1. Add to CONFIG_DIRS

```diff
 CONFIG_DIRS=(
   hypr omarchy fastfetch alacritty foot ghostty kitty
   btop lazygit uwsm environment.d git fontconfig
   fcitx5 mise starship.toml systemd/user
+  quickshell/wallfx wal wallfx
 )
```

- `quickshell/wallfx` — the wallfx shell is INSIDE `~/.config/quickshell/`,
  which is deliberately NOT mirrored as a whole (the desktop's own shell
  config is managed elsewhere / too big). Only the `wallfx/` subdirectory is
  ours. NOTE: rsync is invoked as `rsync -aL ... "$src/" "${ROOT}/config/${item}/"`
  — nested paths work (config/quickshell/wallfx/), no script change needed.
- `wal` — `~/.config/wal/` holds our `templates/` (vicinae.toml). The cache
  side (`~/.cache/wal`) is generated, never mirrored. templates/ is small and
  repo-worthy.
- `wallfx` — `~/.config/wallfx/sin-perfil` is user-curated state (the
  contagion blacklist); it changes at runtime when you add names, so it
  belongs in the mirror, unlike the rest of wallkit's config which install.sh
  owns.

## 2. Do NOT add (with reasons)

- `vicinae` — the settings.json merge lives in wallkit's overlay
  (wallkit/overlays/vicinae/settings-merge.json); mirroring the live file
  would fight with vicinae itself, which rewrites settings.json (it drops
  comments on every GUI change — its own header says so).
- vicinae THEMES live in `~/.local/share/vicinae/themes/` — NOT under
  ~/.config, so they can never appear in CONFIG_DIRS. wallkit.toml there is
  generated per-wallpaper by wallkit-set; do not mirror generated state.
  (If it ever needs backing up, it belongs in the `home/` mirror pass or a
  dedicated line — not CONFIG_DIRS, which is .config-only by construction.)
- `fastfetch` is already in CONFIG_DIRS — no change; the patched config.jsonc
  will simply start flowing through. Note: after the wallkit patch the live
  file loses its (already absent) comments and gets reformatted to indent-2;
  the first sync diff will be noisy — expected.

## 3. Already covered, no change needed

- `~/.local/bin/*` (wallkit-set, wallkit-palette, wallkit-cutout,
  wallkit-awwwd-start.sh, wallfx, wall-thumbs.sh) flows through the existing
  bin mirror pass — with one caveat: the bin pass EXCLUDES files matching the
  secret-pattern grep. `wallkit-set` contains the word "token"? — no, but it
  does contain `lockbg`, `palette`, nothing matching
  `password|token|api[_-]?key|secret|BEGIN (RSA|OPENSSH) PRIVATE KEY`. Checked
  by hand: none of the six wallkit scripts match. If a future edit adds e.g.
  a webhook URL, remember `.sync-allowlist` is the review escape hatch.
- `hypr/` — wallkit.lua lands in `~/.config/hypr/` and flows through the
  existing `hypr` CONFIG_DIR once copied there.

## 4. Ordering note

Run sync-from-system.sh AFTER install.sh + the first successful
`wallkit-set`, so the mirrored fastfetch config is the patched one and the
first diff is meaningful rather than half-migrated.
