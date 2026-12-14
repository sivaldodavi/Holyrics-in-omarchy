-- Holyrics is an X11/Java app; keep its windows floating so Hyprland's tiler
-- doesn't manage them (it was designed for non-tiling WMs).
o.window("Holyrics", { float = true, no_blur = true, opaque = true })

-- Projection and wallpaper windows go fullscreen on the projector (HDMI-A-1),
-- never steal focus, never get blurred/dimmed, and keep the screen awake.
o.window({ class = "Holyrics", title = "^(Presentation.*|Wallpaper - Public)$" }, {
  float = true,
  fullscreen = true,
  monitor = "HDMI-A-1",
  no_anim = true,
  no_focus = true,
  no_blur = true,
  opaque = true,
  no_dim = true,
  no_shadow = true,
  idle_inhibit = "always",
  ["hyprbars:no_bar"] = true,
})
