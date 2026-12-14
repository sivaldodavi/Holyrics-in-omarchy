---
name: holyrics-omarchy
description: Install and run Holyrics on Omarchy (Hyprland/Wayland), fixing XWayland primary output, GTK2 dependency, floating windows, and projection to a secondary monitor/projector. Use when setting up Holyrics on an Omarchy/Hyprland desktop.
---

# Holyrics on Omarchy

This skill replicates a working setup of Holyrics on Omarchy (Hyprland, Wayland).

## When to use

- Installing Holyrics on Omarchy.
- Holyrics windows are tiled/misplaced under Hyprland.
- Projection opens on the laptop panel instead of the projector.
- JavaFX shows `no suitable pipeline found` / blank windows.

## Prerequisites

- Omarchy with Hyprland.
- A secondary monitor/projector connected in **extended** mode.
- Holyrics installer downloaded (`.run` / AppImage).

## Steps

### 1. Extract and install Holyrics

```bash
cd ~/Downloads
./Holyrics-linux-setup.run --appimage-extract
cd squashfs-root
./AppRun --mode text --prefix /opt/Holyrics
```

### 2. Install GTK2 (JavaFX 8 dependency)

```bash
wget https://archive.archlinux.org/packages/g/gtk2/gtk2-2.24.33-5-x86_64.pkg.tar.zst -O /tmp/gtk2.pkg.tar.zst
sudo pacman -U /tmp/gtk2.pkg.tar.zst
```

### 3. Desktop entry

Create `~/.local/share/applications/holyrics.desktop`:

```ini
[Desktop Entry]
Name=Holyrics
Exec=/opt/Holyrics/Holyrics/jre/bin/java -Xmx800m -Xms800m -XX:MaxDirectMemorySize=512m -Dfile.encoding=UTF-8 -Dsun.java2d.d3d=false -jar /opt/Holyrics/Holyrics.jar
Icon=holyrics
Type=Application
Terminal=false
Categories=AudioVideo;
```

### 4. XWayland primary output

In `~/.config/hypr/autostart.lua`:

```lua
hl.on("hyprland.start", function()
  hl.exec_cmd("xrandr --output eDP-1 --primary")
end)
```

### 5. Projector scale

```bash
omarchy hyprland monitor scaling --monitor HDMI-A-1 1
```

### 6. Window rules

Create `~/.config/hypr/holyrics.lua`:

```lua
o.window("Holyrics", { float = true })

o.window({ class = "Holyrics", title = "Presentation.*" }, {
  float = true,
  fullscreen = true,
  monitor = "HDMI-A-1",
  no_anim = true,
  no_focus = true,
})

o.window({ class = "Holyrics", title = "Wallpaper - Public" }, {
  float = true,
  fullscreen = true,
  monitor = "HDMI-A-1",
  no_anim = true,
  no_focus = true,
})
```

Load it in `~/.config/hypr/hyprland.lua`:

```lua
require("hypr.holyrics")
```

### 7. Reload and validate

```bash
hyprctl reload
hyprctl configerrors
```

## Verification

- Main window floats on `eDP-1`.
- Starting a public projection creates `Presentation - Public` (and BG layers) on `HDMI-A-1` in fullscreen.
- No config errors.

## Troubleshooting

- Projection on wrong monitor: check exact titles with `hyprctl clients` and add missing patterns.
- Blank windows: install GTK2.
- AppImage fails: extract it first.
- Projector image wrong size: set scale to 1.

## Notes

- Auxiliary empty-title windows are left floating; auto-hiding them broke startup.
- AV1 videos may show black; convert to H.264/AAC.
