# Holyrics on Omarchy (Hyprland / Wayland)

> Run **Holyrics** (a JavaFX/X11 presentation app) smoothly on **Omarchy** (Hyprland, Wayland), including **floating windows** and **projection to a secondary monitor/projector**.

This repository documents a working setup and provides a reusable skill so others can replicate it.

---

## Table of contents

- [Environment](#environment)
- [Problems we hit](#problems-we-hit)
- [What we did (step by step)](#what-we-did-step-by-step)
- [Configuration files](#configuration-files)
- [How projection works now](#how-projection-works-now)
- [Troubleshooting](#troubleshooting)
- [Notes and limitations](#notes-and-limitations)
- [References](#references)

---

## Environment

- **OS/Distro:** Arch Linux (Omarchy)
- **WM:** Hyprland (Wayland)
- **App:** Holyrics (Java 8 / JavaFX 8, shipped with its own JRE)
- **Primary monitor:** `eDP-1` (1366x768, laptop panel)
- **Secondary monitor/projector:** `HDMI-A-1` (800x600, BenQ PJ), connected in **extended** mode (not mirrored)
- **Holyrics install path:** `/opt/Holyrics`
- **Holyrics version tested:** v2.30.0

---

## Problems we hit

1. **FUSE missing (`libfuse.so.2`)**  
   The downloaded Holyrics installer is an AppImage-style `.run`. Running it directly failed because `libfuse.so.2` was not available.

2. **JavaFX needs GTK2 (`libgtk-x11-2.0.so.0`)**  
   Holyrics uses JavaFX 8, which depends on GTK2. On a modern Arch system GTK2 is not installed by default, causing `no suitable pipeline found` / blank windows.

3. **Tiling WM vs. non-tiling app**  
   Holyrics was designed for non-tiling WMs. Under Hyprland, its windows get tiled, which breaks the expected layout and projection behavior.

4. **Projection went to the wrong monitor**  
   The projection (public screen) opened on the laptop panel instead of the projector. XWayland apps pick the "primary" output, which was not set correctly.

5. **Wrong scale on the projector**  
   The projector monitor defaulted to scale `2`, making the 800x600 projection logically 400x300 and visually wrong.

6. **Auxiliary/empty windows clutter**  
   Holyrics creates several auxiliary windows (800x800 previews/controls) with empty titles that float around and clutter the desktop. We tried to auto-hide them, but that broke app startup, so we reverted it (see [Notes](#notes-and-limitations)).

---

## What we did (step by step)

### 1. Extracted the AppImage instead of installing FUSE

```bash
cd ~/Downloads
# Extract the .run installer (AppImage) without FUSE
./Holyrics-linux-setup.run --appimage-extract
```

Then ran the extracted installer in text mode, installing to `/opt/Holyrics`:

```bash
cd squashfs-root
./AppRun --mode text --prefix /opt/Holyrics
```

### 2. Installed GTK2 from the Arch Linux Archive

```bash
# Download gtk2 2.24.33-5 (Arch Linux Archive)
wget https://archive.archlinux.org/packages/g/gtk2/gtk2-2.24.33-5-x86_64.pkg.tar.zst -O /tmp/gtk2.pkg.tar.zst
sudo pacman -U /tmp/gtk2.pkg.tar.zst
```

This provides `/usr/lib/libgtk-x11-2.0.so.0`, fixing JavaFX's pipeline.

### 3. Created a desktop entry and icons

`~/.local/share/applications/holyrics.desktop`:

```ini
[Desktop Entry]
Name=Holyrics
Comment=Agilidade, praticidade e organização na apresentação de letras e versículos
Icon=holyrics
Exec=/opt/Holyrics/Holyrics/jre/bin/java -Xmx800m -Xms800m -XX:MaxDirectMemorySize=512m -Dfile.encoding=UTF-8 -Dsun.java2d.d3d=false -jar /opt/Holyrics/Holyrics.jar
Categories=AudioVideo;
Keywords=projection,multimedia,videos,music,songs,worship
StartupNotify=false
Terminal=false
Type=Application
```

Icons were placed in `~/.local/share/icons` (e.g. `holyrics.png`).

### 4. Set the laptop panel as the XWayland primary output

In `~/.config/hypr/autostart.lua`:

```lua
hl.on("hyprland.start", function()
  hl.exec_cmd("xrandr --output eDP-1 --primary")
end)
```

This ensures X11/XWayland apps (Holyrics) open on the laptop panel by default.

### 5. Fixed the projector scale

```bash
omarchy hyprland monitor scaling --monitor HDMI-A-1 1
```

(Or set it in the monitor panel.) This makes the 800x600 projector use scale `1`.

### 6. Added Hyprland window rules for Holyrics

`~/.config/hypr/holyrics.lua`:

```lua
-- Holyrics is an X11/Java app; keep its windows floating so Hyprland's tiler
-- doesn't manage them (it was designed for non-tiling WMs).
o.window("Holyrics", { float = true })

-- Projection windows go fullscreen on the projector (HDMI-A-1).
o.window({ class = "Holyrics", title = "Presentation.*" }, {
  float = true,
  fullscreen = true,
  monitor = "HDMI-A-1",
  no_anim = true,
  no_focus = true,
})

-- Wallpaper/background projection window also goes to the projector.
o.window({ class = "Holyrics", title = "Wallpaper - Public" }, {
  float = true,
  fullscreen = true,
  monitor = "HDMI-A-1",
  no_anim = true,
  no_focus = true,
})
```

Loaded from `~/.config/hypr/hyprland.lua`:

```lua
require("hypr.holyrics")
```

### 7. Reloaded and validated

```bash
hyprctl reload
hyprctl configerrors   # should be empty
```

---

## Configuration files

### `~/.config/hypr/holyrics.lua`

See above.

### `~/.config/hypr/autostart.lua` (relevant part)

```lua
hl.on("hyprland.start", function()
  hl.exec_cmd("xrandr --output eDP-1 --primary")
end)
```

### `~/.config/hypr/hyprland.lua` (relevant line)

```lua
require("hypr.holyrics")
```

---

## How projection works now

1. The main Holyrics window stays floating on `eDP-1`.
2. When you start a **public projection**, Holyrics creates windows whose titles start with `Presentation -` (e.g. `Presentation - Public`, `Presentation - Video BG Layer 1`, `Presentation - Video BG Layer 1 - Color Base`).
3. The window rules above match those titles and force them to:
   - float,
   - go fullscreen,
   - open on `HDMI-A-1`,
   - skip animation and not steal focus.
4. The `Wallpaper - Public` window (background) is handled the same way.

Result: the projection lands on the projector in fullscreen, while the control window remains on the laptop.

---

## Troubleshooting

- **Projection still opens on the laptop panel**  
  Check the exact window title: `hyprctl clients | grep -i presentation`. If a new title pattern appears, add it to `holyrics.lua` (e.g. `title = "New Title.*"`).

- **`no suitable pipeline found` / blank windows**  
  GTK2 is missing. Install `gtk2` (see step 2).

- **AppImage won't run (`libfuse.so.2`)**  
  Extract it (`--appimage-extract`) and run the extracted installer, as in step 1.

- **Projector image is tiny/huge**  
  Check the monitor scale: `hyprctl monitors`. Set it to `1` for `HDMI-A-1`.

- **Config errors after editing**  
  Run `hyprctl reload` then `hyprctl configerrors` and fix the reported lines.

- **Auxiliary 800x800 windows clutter the desktop**  
  These are Holyrics previews/controls with empty titles. We tried auto-hiding them (sending to a special workspace), but that broke app startup, so it was reverted. Minimize/close them manually if needed.

---

## Notes and limitations

- The setup assumes the projector is connected as `HDMI-A-1` in extended mode. If you use a different output, update `monitor = "HDMI-A-1"` in `holyrics.lua`.
- The empty-title auxiliary windows are left floating because auto-hiding broke startup. A safer, more targeted approach (e.g. matching by size or via an event listener) could be added later.
- AV1 videos may show a black screen in Holyrics; converting to H.264/AAC may be necessary.

---

## References

- Hyprland Window Rules: https://wiki.hypr.land/Configuring/Window-Rules/
- Omarchy docs: https://omarchy.org
- Holyrics: https://www.holyrics.com
