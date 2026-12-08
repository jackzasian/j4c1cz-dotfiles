#!/usr/bin/env bash
# wallkit-install-themes.sh — install the curated anime theme packs for Omarchy.
#
# Multi-theme repos are unpacked to /tmp and each theme dir is copied into
# ~/.config/omarchy/themes (the engine's user theme path — omarchy-theme-set
# and the picker's theme rotation see them immediately). Single-theme repos go
# through omarchy-theme-install. Idempotent: existing theme dirs are kept.
#
# Sources (as of 2026-12): see wallkit/README.md "Theme packs".
set -uo pipefail

TMP="$(mktemp -d /tmp/omarchy-pack.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT
THEMES="$HOME/.config/omarchy/themes"
mkdir -p "$THEMES"

# repo -> space-separated theme-dir names INSIDE the repo ("." = repo root is the theme)
MULTI=(
    "qaxxorovxd/omarchy-themes:"          # Kagerou — all 影-* dirs
    "xJaike/jakesidequests-omarchy-themes:"  # 132 anime/gaming themes
    "jasper-nan/omarchy-anime-themes:"    # 11 anime IP themes (Frieren, CSM, JJK...)
)
SINGLE=(
    Madhukumar511/omarchy-shinsekai-theme
    devgtv/omarchy-japan-night-theme
    OldJobobo/omarchy-01-theme
    Lohan-Pieterse/omarchy-konbini-theme
    TheAhumMaitra/omarchy-your-name-theme
    gustavohariel/omarchy-berserk-1997-theme
    justpurv/omarchy-waifu-theme
    Mateo2015/omarchy-naruto-theme
    mabster/omarchy-dandadan-theme
    Korgen-Jurai/omarchy-primrose-theme
    AsemHub/omarchy-clawmarchy-theme
)

fetch() { # fetch <repo> -> echoes the extracted dir
    local repo="$1" name
    name="$(basename "$repo")"
    local dir="$TMP/$name"
    # Reuse a previous download if one is lying around (or a manual clone).
    # gh-api tarballs extract owner-prefixed: justpurv-omarchy-waifu-theme-<sha>.
    for cand in "$dir" "/tmp/omarchy-packs/$name" "/tmp/omarchy-packs/$name-main" \
                /tmp/omarchy-packs/*-"$name"-*; do
        [ -d "$cand" ] && [ -n "$(find "$cand" -maxdepth 3 -name colors.toml -print -quit 2>/dev/null)" ] \
            && { echo "$cand"; return 0; }
    done
    echo "wallkit: fetching $repo ..." >&2
    for branch in main master; do
        if curl -sfL --max-time 900 "https://codeload.github.com/$repo/tar.gz/refs/heads/$branch" \
           | tar xz -C "$TMP" 2>/dev/null; then
            [ -d "$TMP/$name-$branch" ] && mv "$TMP/$name-$branch" "$dir" 2>/dev/null
            [ -d "$dir" ] && { echo "$dir"; return 0; }
        fi
    done
    echo "wallkit: FAILED to fetch $repo" >&2
    return 1
}

install_multi() {
    local repo="$1" dir name n=0
    dir="$(fetch "$repo")" || return 1
    name="$(basename "$repo")"
    # A theme dir is any dir holding colors.toml; copy those not installed yet.
    while IFS= read -r t; do
        local tgt="$THEMES/$(basename "$t")"
        if [ -e "$tgt" ]; then
            echo "  keep existing: $(basename "$t")"
        else
            cp -a "$t" "$tgt" && n=$((n + 1))
        fi
    done < <(find "$dir" -mindepth 1 -maxdepth 3 -type d -name colors.toml -exec dirname {} \;)
    echo "wallkit: $name -> $n new theme(s)"
}

install_single() {
    local repo="$1" name dir
    name="$(basename "$repo")"
    [ -e "$THEMES/$name" ] && { echo "wallkit: keep existing $name"; return 0; }
    dir="$(fetch "$repo")" || return 1
    # Normalize: the theme is the dir containing colors.toml (root or subdir).
    local ct
    ct="$(find "$dir" -maxdepth 2 -name colors.toml | head -1)"
    if [ -n "$ct" ]; then
        cp -a "$(dirname "$ct")" "$THEMES/$name"
        echo "wallkit: installed $name"
    else
        echo "wallkit: $name has no colors.toml — skipping" >&2
    fi
}

for r in "${MULTI[@]}"; do install_multi "${r%:}"; done
for r in "${SINGLE[@]}"; do install_single "$r"; done

echo
echo "wallkit: installed theme set now:"
omarchy-theme-list 2>/dev/null | sed 's/^/  /' | head -40
