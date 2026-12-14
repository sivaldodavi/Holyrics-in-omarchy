-- Add to ~/.config/hypr/autostart.lua
hl.on("hyprland.start", function()
  hl.exec_cmd("xrandr --output eDP-1 --primary")
end)
