-- Keep only your personal keybinding overrides here. Add new bindings with
-- o.bind or replace defaults with o.rebind.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding. o.rebind takes the same arguments as o.bind.
-- This example replaces the default file manager with Flea.
-- o.rebind("SUPER + SHIFT + F", "File manager", { launch = "flea" })

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { panel = "omarchy.emojis" })

-- Screenshots: drag the area, then the editor opens (Enter or Ctrl+S = copy + save).
-- In the editor: Enter = copy + save, Ctrl+C = copy only, Ctrl+S = save only.
o.rebind("PRINT", "Screenshot (edit first)", "omarchy-capture-screenshot --editor=overlay")
o.rebind("SUPER + CTRL + ALT + C", "Screenshot (edit first)", "omarchy-capture-screenshot --editor=overlay")

-- Hex dictation: hold Right Super (right Cmd on the Mac keyboard) to talk, release to paste.
-- Hyprland catches the key because Hex can't see global shortcuts on Wayland.
o.bind_hold("SUPER + Super_R", "Start Hex dictation (hold)", "hex dictation start", "Stop Hex dictation", "hex dictation stop", { ignore_mods = true })
-- Hex's own shortcuts are desktop-assigned (global shortcuts portal): give them their keys.
-- Pass Space through so Electron sees the full chord and leaves the composer focused.
o.bind("ALT + SPACE", "Hex dictation (hold)", hl.dsp.global("anomaly.hex:dictation"), { non_consuming = true })
o.bind("CTRL + ALT + V", "Hex paste last dictation", hl.dsp.global("anomaly.hex:paste-last"))

-- Scrolling layout: make the focused column exactly half the screen wide.
o.bind("SUPER + ALT + H", "Half-width window", hl.dsp.layout("colresize 0.5"))

-- Full width that stays in the scrolling layout, so Super+Left/Right still reach the
-- neighbouring windows (Omarchy's "maximized" covers them). Press again to go back.
o.rebind("SUPER + ALT + F", "Full width (toggle)", hl.dsp.layout("colresize +conf"))

-- Mac-style Option accents (ç, é, ã, ...): see mac-accents.lua
require("hypr.mac-accents")
