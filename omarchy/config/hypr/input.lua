-- Keep only your personal input overrides here. Uncommented settings below
-- replace Omarchy's defaults.

-- Keyboard layout and options.
-- See https://wiki.hypr.land/Configuring/Basics/Variables/#input
-- hl.config({
--   input = {
--     -- Use multiple keyboard layouts and switch between them with Left Alt + Right Alt.
--     kb_layout = "us,dk,eu",
--     kb_options = "omarchy:shift_caps_compose,grp:alts_toggle",
--
--     -- Use a specific keyboard variant if needed (e.g. intl for international keyboards).
--     kb_variant = "intl",
--
--     -- Change speed of keyboard repeat.
--     repeat_rate = 40,
--     repeat_delay = 250,
--
--     -- Start with numlock on by default.
--     numlock_by_default = true,
--
--     -- Increase sensitivity for mouse/trackpad (default: 0).
--     sensitivity = 0.35,
--
--     -- Turn off mouse acceleration (default: adaptive).
--     accel_profile = "flat",
--
--     touchpad = {
--       -- Use natural (inverse) scrolling.
--       natural_scroll = true,
--
--       -- Use two-finger clicks for right-click instead of lower-right corner.
--       clickfinger_behavior = true,
--
--       -- Control the speed of your scrolling.
--       scroll_factor = 0.4,
--
--       -- Enable the touchpad while typing.
--       disable_while_typing = false,
--
--       -- Left-click-and-drag with three fingers.
--       drag_3fg = 1,
--     },
--   },
-- })

-- App-specific touchpad scroll speeds.
-- o.window("(Alacritty|kitty)", { scroll_touchpad = 1.5 })
-- o.window("foot", { scroll_touchpad = 2.0 })
-- o.window("com.mitchellh.ghostty", { scroll_touchpad = 0.2 })

-- Enable touchpad gestures for changing workspaces.
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Gestures/
-- hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Enable touchpad gestures for moving focus (helpful on scrolling layout).
-- hl.gesture({ fingers = 3, direction = "left", action = function() hl.dispatch(hl.dsp.focus({ direction = "l" })) end })
-- hl.gesture({ fingers = 3, direction = "right", action = function() hl.dispatch(hl.dsp.focus({ direction = "r" })) end })

-- Apple Magic Trackpad (Bluetooth): faster pointer speed. Range -1.0 to 1.0, default 0.
hl.device({
  name = "apple-inc.-magic-trackpad",
  sensitivity = 0.8,  -- flat profile: pointer speed x1.8 (was 0.5 = x1.5; +20%)
  accel_profile = "flat", -- same cursor distance however fast you swipe
  scroll_factor = 0.45,   -- Omarchy default is 0.4
  drag_3fg = 1,           -- left-click-and-drag with three fingers
})

-- Four-finger horizontal swipe walks through windows, then desktops, as one strip (three fingers are for
-- dragging). Fingers left = the window to the left; past the first window it goes to the previous desktop.
-- Fingers right = the window to the right, then the next desktop.
local function swipe_step(dir)
  local active = hl.get_active_window()
  if active and not active.floating and active.workspace then
    for _, w in ipairs(hl.get_windows()) do
      if w ~= active and w.mapped and not w.floating and w.workspace and w.workspace.id == active.workspace.id
        and ((dir == "l" and w.at.x < active.at.x) or (dir == "r" and w.at.x > active.at.x)) then
        hl.dispatch(hl.dsp.focus({ direction = dir }))
        return
      end
    end
  end
  hl.dispatch(hl.dsp.focus({ workspace = dir == "l" and "r-1" or "r+1" }))
end
hl.gesture({ fingers = 4, direction = "left", action = function() swipe_step("l") end })
hl.gesture({ fingers = 4, direction = "right", action = function() swipe_step("r") end })
