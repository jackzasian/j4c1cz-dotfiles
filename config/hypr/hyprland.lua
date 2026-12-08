-- ~/.config/hypr/hyprland.lua — Quattro entry point  (2026-08-11, DRAFT)
--
-- Based on Quattro's shipped config/hypr/hyprland.lua, extended with the extra
-- modules this machine needs. Ported from the 21 `source =` lines of the old
-- ~/.config/hypr/hyprland.conf.

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Load Omarchy defaults. Replaces these old source lines, which are now all
-- inside this one require:
--   default/hypr/autostart.conf, bindings/{media,clipboard,tiling-v2,utilities}.conf,
--   envs.conf, looknfeel.conf, input.conf, windows.conf
-- Kill the preinstalled-app bindings block (applications.lua's
-- `if o.preinstalled_bindings_enabled() then ...`) BEFORE defaults load:
-- it double-registers 21 combos we re-declare ourselves (e.g. SUPER+SHIFT+W
-- = Omawrite vs our WeChat, SUPER+ALT+RETURN = Tmux vs our Zellij, and
-- SUPER+SHIFT+SLASH launching both 1Password AND Bitwarden). Every app we
-- actually use is re-declared in hypr.bindings below.
omarchy_preinstalled_bindings = false
require("default.hypr.omarchy")

-- Personal overrides, loaded after Omarchy's defaults so package updates can
-- improve the defaults without rewriting these files.
require("hypr.monitors")     -- monitors + workspace->monitor map
require("hypr.input")        -- keyboard, touchpad, native gestures
require("hypr.bindings")     -- 52 bindings
require("hypr.looknfeel")    -- rounding, groupbar, workspace animation, cursor
require("hypr.webapps")     -- Zen web app windows (must load after looknfeel)
require("hypr.autostart")    -- login app layout, hyprpm, dock lights
require("hypr.plugins")      -- dynamic-cursors, Hyprspace, hyprgrass (inert)
require("hypr.envs-local")   -- fcitx5 IM modules, XREAL
require("hypr.wallkit")      -- wallkit: awww daemon, wallpaper transition shell, picker (SUPER+ALT+W)

-- Toggle config flags dynamically. Replaces
--   source = ~/.local/state/omarchy/toggles/hypr/*.conf
-- Quattro's toggles are Lua (~/.local/state/omarchy/toggles/hypr/flags.lua,
-- written by the upgrade). NOTE: your old toggles dir also held
-- window-no-gaps.conf, which will NOT be picked up. Check whether Quattro has an
-- equivalent toggle (`omarchy toggle` / the shell's Toggles menu) before
-- reimplementing it.
require("default.hypr.toggles")

-- Full-opacity overrides for apps whose default opacity is unwanted.
-- Loaded after the toggles so no earlier rule can win.
require("hypr.apps-opacity")

-- The theme's hyprland.conf (`source = ~/.config/omarchy/current/theme/hyprland.conf`)
-- is no longer sourced by hand — Quattro's theming handles it, and the current
-- path moved to ~/.local/state/omarchy/current. See docs/theming.md.

-- ── hyprmoncfg generated monitor layout (MUST stay last) ─────────────────────
-- hyprmoncfgd writes the active profile's monitor config to this file; the
-- target is set by HYPRMONCFG_MONITORS_CONF in
-- ~/.config/systemd/user/hyprmoncfgd.service.d/monitors-conf.conf, because its
-- default target (~/.config/hypr/monitors.lua) is hand-maintained here and the
-- daemon rightly refuses to overwrite it.
--
-- `hyprmoncfg doctor` requires this to load LAST and matches the line below
-- literally — do not reformat or guard it, or the daemon will append its own
-- duplicate. Safety comes from the file always existing (see its stub header)
-- rather than from a guard. monitors.lua stays as the fallback layout.

-- Added by hyprmoncfg: its generated monitor rules load last, so nothing before this can override the applied layout.
do local path = os.getenv("HOME") .. "/.config/hypr/hyprmoncfg-monitors.lua"; local file = io.open(path, "r"); if file then file:close(); dofile(path) end end
