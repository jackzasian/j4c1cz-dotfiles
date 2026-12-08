#!/bin/sh
# wallkit-awwwd-start.sh — brings up the awww wallpaper daemon and guarantees
# there is ALWAYS a wallpaper set, also on the first boot of a machine that has
# just installed wallkit.
#
# Adapted from pocket-dots' ~/.config/hypr/awww-start.sh (GPL-3.0, diegoMalagrida).
# The bug it guards against: `awww restore` returns 0 even when it restored
# nothing, so on a fresh install the screen stays black with correct colours.
# The fix: after the restore, ASK awww what it is showing (`awww query`) and
# only re-theme through wallkit-set if some output was left without an image.
#
# Changes vs the pocket-dots original:
#   * binaries are looked up in PATH (no hardcoded /usr/bin — the nix profile
#     does not live there);
#   * the fallback re-theme calls ~/.local/bin/wallkit-set instead of
#     set-wallpaper.sh, so the palette → omarchy theme → vicinae chain runs too.
#
# Called once by hypr/wallkit.lua on hyprland.start. Everything after the
# daemon probe runs in the background so Hyprland's startup never waits.

uid="$(id -u)"

if ! pgrep -u "$uid" -x awww-daemon >/dev/null 2>&1; then
    awww-daemon >/dev/null 2>&1 &
fi

(
    # Wait for the daemon. The probe is `awww query`, not `awww restore`:
    # query really fails while there is no socket ("Socket file ... not found")
    # and touches nothing, so it is the honest check for "it is up now".
    listo=0
    intento=0
    while [ "$intento" -lt 50 ]; do
        if awww query >/dev/null 2>&1; then
            listo=1
            break
        fi
        intento=$((intento + 1))
        sleep 0.1
    done
    [ "$listo" = 1 ] || exit 0

    awww restore >/dev/null 2>&1

    # Was any output left without an image? It counts lines (one per monitor)
    # instead of looking only at the first, so a second monitor without a
    # wallpaper gets one too.
    salidas="$(awww query 2>/dev/null | wc -l)"
    con_fondo="$(awww query 2>/dev/null | grep -c 'currently displaying: image:')"
    [ "${salidas:-0}" -gt 0 ] || exit 0
    [ "${con_fondo:-0}" -lt "${salidas:-0}" ] || exit 0   # wallpaper already set: touch nothing

    # Which wallpaper to set. First the one pywal used last time (~/.cache/wal/wal
    # holds its path): that way the first-boot wallpaper is EXACTLY the image the
    # palette already on screen came from, and there is no odd jump in colour.
    # Otherwise the first image in ~/Pictures/wallpapers (alphabetical order).
    img=""
    if [ -r "$HOME/.cache/wal/wal" ]; then
        img="$(head -n 1 "$HOME/.cache/wal/wal" 2>/dev/null)"
        [ -n "$img" ] && [ -f "$img" ] || img=""
    fi
    if [ -z "$img" ] && [ -d "$HOME/Pictures/wallpapers" ]; then
        img="$(find "$HOME/Pictures/wallpapers" -maxdepth 1 -type f \
                 \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null \
               | sort | head -n 1)"
    fi
    [ -n "$img" ] && [ -f "$img" ] || exit 0

    # wallkit-set is the right path: it sets the wallpaper AND re-themes
    # everything (omarchy theme, vicinae, fastfetch cutout). It needs
    # ~/.local/bin in PATH and Hyprland does not always inherit it.
    if [ -x "$HOME/.local/bin/wallkit-set" ]; then
        PATH="$HOME/.local/bin:$PATH"
        export PATH
        "$HOME/.local/bin/wallkit-set" "$img" >/dev/null 2>&1
    else
        # Without the script, at least let something show.
        awww img "$img" >/dev/null 2>&1
    fi
) >/dev/null 2>&1 &

exit 0
