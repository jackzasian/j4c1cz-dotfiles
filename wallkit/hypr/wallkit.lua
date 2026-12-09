-- wallkit.lua — wallpaper engine integration for Hyprland 0.56+ (Lua config).
--
-- Loaded from ~/.config/hypr/hyprland.lua with:
--     require("hypr.wallkit")
-- (same module style as hypr.monitors / hypr.bindings; `hl` is the Hyprland
-- object Hyprland injects into every module). Everything here is safe to
-- re-run on `hyprctl reload`: binds and layer rules are re-declared, not
-- duplicated, and the autostart block only fires on hyprland.start.
--
-- What it wires up (see wallkit/README.md):
--   * awww daemon + first-boot wallpaper guarantee (wallkit-awwwd-start.sh)
--   * the wallfx quickshell instance: the shell that DRAWS the wallpaper
--     transitions and hosts the Super+Shift+W picker
--   * the picker's global shortcut, same dispatcher name pocket-dots binds:
--     `bind = $mainMod SHIFT, W, global, quickshell:wallpaper`
--   * layer rules: no_anim on the transition layers (their own fades are
--     timed; a compositor fade on top would let the awww switch show
--     through), blur on vicinae's launcher layer.

local HOME = os.getenv("HOME")

-- ─── autostart ───────────────────────────────────────────────────────────────
hl.on("hyprland.start", function()
    -- awww-daemon + `awww restore`, and a first-boot wallpaper if some output
    -- was left without an image. Backgrounds itself; Hyprland never waits.
    hl.exec_cmd(HOME .. "/.local/bin/wallkit-awwwd-start.sh")

    -- The wallfx shell. `-n` = no duplicate instance; a second start of the
    -- same path is a no-op. It is a plain exec-once (not a systemd unit):
    -- wallkit is a dotfiles component, and Hyprland already restarts it with
    -- the session. If it ever needs supervision, see pocket-dots'
    -- quickshell.service for the unit shape.
    hl.exec_cmd("quickshell -n -p " .. HOME .. "/.config/quickshell/wallfx")
end)

-- ─── the picker ──────────────────────────────────────────────────────────────
-- Dispatcher name matches pocket-dots exactly: quickshell's GlobalShortcut
-- named "wallpaper" registers as `quickshell:wallpaper`. Verify after the
-- first session with `hyprctl globalshortcuts | grep wallpaper`.
--
-- SUPER+SHIFT+W stays WeChat's (hypr/bindings.lua gave it that deliberately and
-- Omawrite was moved off it to SUPER+SHIFT+CTRL+W), so the picker lives on
-- SUPER+ALT+W — free on this machine as of the wallkit integration.
hl.bind("SUPER + ALT + W", hl.dsp.global("quickshell:wallpaper"))

-- Cycle to the next theme (full wallkit retheme pipeline runs per switch).
hl.bind("SUPER + ALT + T", hl.dsp.exec_cmd("/home/jackz/.local/bin/wallkit-theme-next"))

-- Remove a theme: pick from installed user themes, confirm, gone.
-- (Independent of the theme-manager plugin's Delete key, which no-ops when the
-- search box has focus or the active/stock theme is highlighted.)
hl.bind("SUPER + ALT + R", hl.dsp.exec_cmd("omarchy-theme-remove"))

-- ─── layer rules ─────────────────────────────────────────────────────────────
-- wallpaper: it covers the whole screen, so sliding it would show the edge it
-- comes in through. Its stage already fades by itself.
hl.layer_rule({
    name    = "wallkit-wallpaper-no-anim",
    match   = { namespace = "^(quickshell:wallpaper)$" },
    no_anim = true,
})

-- wallfx: the wallpaper transition. It fades itself in over a copy of what
-- awww is showing and only then switches awww underneath; a compositor fade
-- on top of that would let the switch show through.
hl.layer_rule({
    name    = "wallkit-wallfx-no-anim",
    match   = { namespace = "^(quickshell:wallfx)$" },
    no_anim = true,
})

-- vicinae: compositor-side blur behind the launcher. vicinae runs as a layer
-- surface (layer_shell.enabled in its settings.json), and the launcher window
-- opacity must be < 1 for blur to be visible (wallkit sets 0.92).
--
-- The namespace below is the vicinae DEFAULT layer namespace ("vicinae") —
-- VERIFY it on this machine before trusting the rule:
--     hyprctl layers | grep -i vicinae     # while the launcher is open
-- If it comes back as e.g. "vicinae:launcher", put that exact string in the
-- match. A rule pointing at a namespace nobody declares is inert, not harmful.
hl.layer_rule({
    name  = "wallkit-vicinae-blur",
    match = { namespace = "^(vicinae)$" },
    blur  = true,
})

return {}
