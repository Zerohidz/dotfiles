-- Change the default Omarchy look'n'feel.

-- https://wiki.hypr.land/Configuring/Basics/Variables/#general
-- hl.config({
--   general = {
--     -- No gaps between windows or borders.
--     gaps_in = 0,
--     gaps_out = 0,
--     border_size = 0,
--
--     -- Change to niri-like side-scrolling layout.
--     layout = "scrolling",
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#decoration
-- hl.config({
--   decoration = {
--     -- Use round window corners.
--     rounding = 8,
--
--     -- Dim unfocused windows (0.0 = no dim, 1.0 = fully dimmed).
--     dim_inactive = true,
--     dim_strength = 0.15,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#animations
-- hl.config({
--   animations = {
--     -- Disable all animations.
--     enabled = false,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#layout
-- hl.config({
--   layout = {
--     -- Avoid overly wide single-window layouts on wide screens.
--     single_window_aspect_ratio = { 1, 1 },
--   },
-- })

-- https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/
-- hl.config({
--   scrolling = {
--     -- See only one column per screen instead of two.
--     column_width = 0.97,
--   },
-- })

hl.config({
	animations = {
		-- Ana anahtar açık olmalı, yoksa alt ayarların hiçbiri devreye girmez.
		enabled = true,
	},
})

-- Workspace geçiş animasyonunu aç.
hl.animation({
	leaf = "workspaces",
	enabled = true,
	speed = 1, -- 1 birim = 100ms, istediğin gibi ayarla
	bezier = "default", -- veya hl.curve ile tanımladığın kendi eğrin
})

hl.config({
	decoration = {
		-- Use round window corners.
		rounding = 10,

		-- -- Dim unfocused windows (0.0 = no dim, 1.0 = fully dimmed).
		-- dim_inactive = true,
		-- dim_strength = 0.15,
	},
})

-- Diğer her şeyi kapalı tut (istemiyorsan).
-- hl.animation({ leaf = "windows", enabled = false })
-- hl.animation({ leaf = "border", enabled = false })
-- hl.animation({ leaf = "fade", enabled = false })
-- hl.animation({ leaf = "layers", enabled = false })

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.

-- @omarchy-glass-start
hl.config({
  decoration = {
    active_opacity = 1.00,
    inactive_opacity = 1.00,
    blur = {
      enabled = true,
      size = 4,
      passes = 2,
      ignore_opacity = true,
      new_optimizations = true,
    },
  },
})
-- @omarchy-glass-end
