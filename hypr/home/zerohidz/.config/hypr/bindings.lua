-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.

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

-- Change an existing binding by unbinding it first, then binding the key again.
-- This example changes SUPER+SPACE from the launcher to the Omarchy root menu.
-- hl.unbind("SUPER + SPACE")
-- o.bind("SUPER + SPACE", "Omarchy menu", "omarchy-menu toggle root")

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + SHIFT + S", nil, "omarchy-capture-screenshot")
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { omarchy = "walker -m symbols" })


hl.unbind("SUPER + SHIFT + F")
o.bind("SUPER + SHIFT + F", "File Manager", "uwsm-app -- xdg-terminal-exec yazi")

-- Editor hotkey should open Neovide directly (GUI), independent of the
-- shared Omarchy default-editor (which stays "nvim" so $EDITOR/git commit
-- etc. keep opening inline in the current terminal instead of a new window).
hl.unbind("SUPER + SHIFT + N")
o.bind("SUPER + SHIFT + N", "Editor", { launch = "neovide" })

-- Claude Code (varsayılan HEY Calendar yerine)
hl.unbind("SUPER + SHIFT + C")
o.bind("SUPER + SHIFT + C", "Claude Code", "uwsm-app -- omarchy-agent --agent claude --app-id=org.omarchy.claude")

-- Klavye modu değiştirme
hl.unbind("SUPER + U")
o.bind("SUPER + U", "Klavye düzeni değiştir", "hyprctl switchxkblayout all next")

-- Transparency toggle: Neovide kendi arka planını GPU'da saydam çiziyor,
-- Hyprland'in default "opaque" toggle'ı bunu düzeltmiyor (arkaplan hâlâ görünüyor).
-- Bu script neovide'da ayrıca g:neovide_opacity'yi RPC ile 1.0'a çekiyor.
hl.unbind("SUPER + BACKSPACE")
o.bind("SUPER + BACKSPACE", "Toggle window transparency", "~/Scripts/toggle_neovide_transparency.sh")

-- Pencereler arası hareket etmek
hl.unbind("SUPER + H")
hl.unbind("SUPER + L")
hl.unbind("SUPER + J")
hl.unbind("SUPER + K")
o.bind("SUPER + H", "Sola odaklan", "~/Scripts/focus.sh left")
o.bind("SUPER + L", "Sağa odaklan", "~/Scripts/focus.sh right")
o.bind("SUPER + J", "Aşağı odaklan", hl.dsp.focus({ direction = "d" }))
o.bind("SUPER + K", "Yukarı odaklan", hl.dsp.focus({ direction = "u" }))

-- Obsidian arkaplanda (special workspace) çalışıyor, LiveSync için.
-- Kapalıysa açar, açık+gizliyse gösterir, açık+görünürse gizler.
hl.unbind("SUPER + SHIFT + O")
o.bind("SUPER + SHIFT + O", "Obsidian aç/göster/gizle", "~/Scripts/toggle_obsidian.sh")


-- OmaRead: panodaki metni veya makale bağlantısını hızlı oku.
o.bind("SUPER + SHIFT + T", "OmaRead", "omarchy-shell shell toggle io.github.rmc507.omaread '{}'")

-- Workspace geçişi Mac ile aynı olsun: Mac'te Ctrl+1..0 (Mission Control).
-- SUPER+1..0 (Omarchy default) de çalışmaya devam ediyor. Chromium'da Ctrl+rakam
-- sekme geçişi bununla yutuluyor; Linux'ta Alt+1..8 de sekme seçiyor.
-- code:10..19 = üst sıradaki 1..0 (Omarchy'nin tiling.lua'sıyla aynı, düzenden bağımsız).
-- Aktif workspace'te tam ekran pencere varsa (oyun, video, sunum) workspace'e geçme;
-- Ctrl(+Shift)+rakamı olduğu gibi o pencereye ilet. Maximize (mode 1) sayılmaz.
-- send_key_state down/up deseni Omarchy'nin bindings/clipboard.lua'sından.
local function fullscreen_active()
  local ws = hl.get_active_workspace()
  return ws ~= nil and ws.has_fullscreen and ws.fullscreen_mode == 2
end

local function unless_fullscreen(dispatcher, mods, key)
  return function()
    if not fullscreen_active() then
      hl.dispatch(dispatcher)
      return
    end
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end

for workspace = 1, 10 do
  local key = "code:" .. tostring(workspace + 9)
  local digit = tostring(workspace % 10)
  o.bind("CTRL + " .. key, "Switch to workspace " .. workspace,
    unless_fullscreen(hl.dsp.focus({ workspace = tostring(workspace) }), "CTRL", digit))
  o.bind("CTRL + SHIFT + " .. key, "Move window to workspace " .. workspace,
    unless_fullscreen(hl.dsp.window.move({ workspace = tostring(workspace) }), "CTRL SHIFT", digit))
end

-- Türkçe klavyede Super+Ü: Omarchy kısayol listesi.
-- Super+K kişisel yukarı odaklan kısayolu olarak kalır.
o.bind("SUPER + udiaeresis", "Keybindings", "omarchy-menu-keybindings")


-- Bar asla gizlenmesin: "Toggle top bar" kısayolu kapatıldı
hl.unbind("SUPER + SHIFT + SPACE")

-- Marketplace eklentileri
o.bind("SUPER + SHIFT + L", "Lock screen explorer", "omarchy-shell lock explore")

o.bind("SUPER + E", "Bird's Eye", "omarchy-shell birdseye toggle")
hl.unbind("SUPER + CTRL + V")
o.bind("SUPER + CTRL + V", "Clipboard Plus", "omarchy-shell shell toggle io.github.idr4n.clipboard-plus")
o.bind("SUPER + CTRL + SHIFT + V", "Clipboard (stock)", "omarchy-shell shell toggle omarchy.clipboard")

-- SUPER+Q (was: Close window) disabled; SUPER+W still closes.
hl.unbind("SUPER + Q")
