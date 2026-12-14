-- Holyrics is an X11/Java app; keep its windows floating so Hyprland's tiler
-- doesn't manage them (it was designed for non-tiling WMs).
o.window("Holyrics", { float = true, no_blur = true, opaque = true })

-- Projection/auxiliary windows created by Holyrics should go fullscreen on the
-- target monitor instead of being tiled or decorated.
o.window({ class = "Holyrics", title = "Presentation.*" }, {
  float = true,
  fullscreen = true,
  monitor = "HDMI-A-1",
  no_anim = true,
  no_focus = true,
  no_blur = true,
  opaque = true,
})

-- Wallpaper/background projection window should also go to the projector.
o.window({ class = "Holyrics", title = "Wallpaper - Public" }, {
  float = true,
  fullscreen = true,
  monitor = "HDMI-A-1",
  no_anim = true,
  no_focus = true,
  no_blur = true,
  opaque = true,
})
