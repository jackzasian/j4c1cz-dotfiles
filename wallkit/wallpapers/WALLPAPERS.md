# wallpapers/anime — provenance

40 anime wallpapers imported from the **Kagerou** Omarchy theme pack
(<https://github.com/qaxxorovxd/omarchy-themes>), commit of record: the
shallow-clone HEAD at import time (2026-12-08). They live here in the repo
(not in the live `~/Pictures/wallpapers`) — `install.sh` copies them in,
never overwriting files that already exist.

## What was taken

- 4 largest images from each of the 9 hue-matched themes (`影-sakura-drift`
  … `影-yugure-ember`, 18 wallpapers each) — size used as the 4K proxy;
- 4 anime-subject images from `影-nanairo` (its 63-wallpaper "colourless"
  mood set), filtered by subject in the filename.

Selection was made from the GitHub git-tree API listing (blob sizes), then
fetched with a blob-filtered sparse checkout. Original layout was
`影-<theme>/backgrounds/<NN>-<tags>.jpg`; here flattened to
`kagerou-<theme>--<NN>-<tags>.jpg` — the `<name>-<suffix>` shape pocket-dots'
picker tooling and `sin-perfil` blacklist expect, flat because the picker
scans `~/Pictures/wallpapers` one level deep. All images are ≥1920 px wide,
most 4K (≥28 of the 40 are >2 MB JPEGs, e.g. 3840×2304).

## Licence / attribution

The pack's repository is MIT **for its theme configuration, installer scripts
and selection/grading pipeline only**. Its LICENSE states explicitly that it
does **NOT** cover the wallpaper artwork in `backgrounds/`: "that art belongs
to its original creators and is redistributed here unmodified in substance,
resized and colour-graded only."

Per-image artists were not recorded by the pack. The upstream README does not
name them either (many are wallhaven-style tag dumps — subject tags in the
filename). Treat every file here as **redistributed without licence to
modify or sell**; if you publish this dotfiles repo publicly, either strip
`wallpapers/anime/` (`.gitignore` it and keep WALLPAPERS.md as the recipe) or
re-derive the set from the upstream repo at install time. The `kagerou-*`
prefix keeps the provenance greppable.

## Regenerating the set

```bash
git clone --depth 1 --filter=blob:none --no-checkout \
  https://github.com/qaxxorovxd/omarchy-themes /tmp/omarchy-themes
cd /tmp/omarchy-themes
# pick N largest per theme from `git ls-tree -r -l HEAD`, then:
git sparse-checkout set --no-cone --stdin < picked-paths.txt
git checkout HEAD
```
