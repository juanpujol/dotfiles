-- Mac-style accents with Option (Alt), as on macOS's US layout:
--   Alt+C = ç (Shift: Ç)
--   Alt+E, then a vowel = acute    (é)    Alt+` then a vowel = grave      (à)
--   Alt+I, then a vowel = circumflex (ê)  Alt+N then a/o/n   = tilde      (ã õ ñ)
--   Alt+U, then a vowel = umlaut   (ü)
-- Add Shift on the vowel for a capital. Any other key, or Escape, cancels.
-- Binds match their modifiers exactly, so Super+Alt+… and Ctrl+Alt+… shortcuts are untouched.

local function type_text(text)
  return hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/omarchy/bin/mac-accent-type '" .. text .. "'")
end

-- The C (or E, N, ...) never reaches the app, so on its own it would see Alt pressed and
-- released alone, which Electron/Chromium apps (Cloudroom, Slack, ...) take as "open the menu",
-- and the menu then swallows the character. An invisible Alt+Pause tells the app Alt was part of
-- a combination.
-- Pause by raw keycode (127): a key name is looked up in the keymap of the keyboard in use
-- and failed there ("key not found"); a keycode needs no lookup. Apps ignore Alt+Pause.
local function cancel_alt_menu()
  hl.dispatch(hl.dsp.send_shortcut({ mods = "ALT", key = "code:127" }))
end

local function alt_then(dispatcher)
  return function()
    cancel_alt_menu()
    hl.dispatch(dispatcher)
  end
end

-- After the vowel, go back to normal keys.
local function typed_then_reset(text)
  return function()
    hl.dispatch(type_text(text))
    hl.dispatch(hl.dsp.submap("reset"))
  end
end

o.bind("ALT + C", "Type ç", alt_then(type_text("ç")))
o.bind("ALT + SHIFT + C", "Type Ç", alt_then(type_text("Ç")))

local capital = {
  ["á"] = "Á",
  ["é"] = "É",
  ["í"] = "Í",
  ["ó"] = "Ó",
  ["ú"] = "Ú",
  ["à"] = "À",
  ["è"] = "È",
  ["ì"] = "Ì",
  ["ò"] = "Ò",
  ["ù"] = "Ù",
  ["â"] = "Â",
  ["ê"] = "Ê",
  ["î"] = "Î",
  ["ô"] = "Ô",
  ["û"] = "Û",
  ["ã"] = "Ã",
  ["õ"] = "Õ",
  ["ñ"] = "Ñ",
  ["ä"] = "Ä",
  ["ë"] = "Ë",
  ["ï"] = "Ï",
  ["ö"] = "Ö",
  ["ü"] = "Ü",
  ["ÿ"] = "Ÿ",
}

local accents = {
  { name = "mac-acute", key = "E", mark = "´", letters = { a = "á", e = "é", i = "í", o = "ó", u = "ú" } },
  { name = "mac-grave", key = "GRAVE", mark = "`", letters = { a = "à", e = "è", i = "ì", o = "ò", u = "ù" } },
  { name = "mac-circumflex", key = "I", mark = "ˆ", letters = { a = "â", e = "ê", i = "î", o = "ô", u = "û" } },
  { name = "mac-tilde", key = "N", mark = "˜", letters = { a = "ã", o = "õ", n = "ñ" } },
  { name = "mac-umlaut", key = "U", mark = "¨", letters = { a = "ä", e = "ë", i = "ï", o = "ö", u = "ü", y = "ÿ" } },
}

for _, accent in ipairs(accents) do
  hl.define_submap(accent.name, function()
    for letter, char in pairs(accent.letters) do
      hl.bind(letter:upper(), typed_then_reset(char))
      hl.bind("SHIFT + " .. letter:upper(), typed_then_reset(capital[char]))
    end
    hl.bind("SPACE", typed_then_reset(accent.mark))
    hl.bind("ESCAPE", hl.dsp.submap("reset"))
    hl.bind("catchall", hl.dsp.submap("reset"))
  end)
  o.bind("ALT + " .. accent.key, "Accent: " .. accent.mark, alt_then(hl.dsp.submap(accent.name)))
end
