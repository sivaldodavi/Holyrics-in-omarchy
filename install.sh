#!/usr/bin/env bash
set -euo pipefail

# Install helper for Holyrics on Omarchy (Hyprland/Wayland).
# Review before running. Assumes Holyrics already installed in /opt/Holyrics.

HYPR_DIR="$HOME/.config/hypr"
HOLYRICS_LUA="$HYPR_DIR/holyrics.lua"
HYPR_LAND="$HYPR_DIR/hyprland.lua"
AUTOSTART="$HYPR_DIR/autostart.lua"

echo "==> Checking GTK2 (JavaFX 8 dependency)..."
if ! ldconfig -p 2>/dev/null | grep -q "libgtk-x11-2.0.so.0"; then
  echo "GTK2 not found. Downloading from Arch Linux Archive..."
  wget -q https://archive.archlinux.org/packages/g/gtk2/gtk2-2.24.33-5-x86_64.pkg.tar.zst -O /tmp/gtk2.pkg.tar.zst
  sudo pacman -U --noconfirm /tmp/gtk2.pkg.tar.zst
else
  echo "GTK2 already present."
fi

echo "==> Creating desktop entry..."
mkdir -p "$HOME/.local/share/applications" "$HOME/.local/share/icons"
cat > "$HOME/.local/share/applications/holyrics.desktop" <<'DESKTOP'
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
DESKTOP

echo "==> Writing Hyprland window rules for Holyrics..."
cat > "$HOLYRICS_LUA" <<'LUA'
-- Holyrics é um app X11/Java; manter janelas flutuantes para o tiler
-- do Hyprland não gerenciá-las (foi feito para WMs não-tiling).
o.window("Holyrics", { float = true, no_blur = true, opaque = true })

-- Janelas de projeção vão para o projetor (HDMI-A-1) em fullscreen.
o.window({ class = "Holyrics", title = "Presentation.*" }, {
  float = true,
  fullscreen = true,
  monitor = "HDMI-A-1",
  no_anim = true,
  no_focus = true,
  no_blur = true,
  opaque = true,
})

-- Janela de wallpaper/fundo da projeção também vai para o projetor.
o.window({ class = "Holyrics", title = "Wallpaper - Public" }, {
  float = true,
  fullscreen = true,
  monitor = "HDMI-A-1",
  no_anim = true,
  no_focus = true,
  no_blur = true,
  opaque = true,
})
LUA

echo "==> Ensuring hyprland.lua loads holyrics rules..."
if ! grep -q 'require("hypr.holyrics")' "$HYPR_LAND"; then
  # insert before the toggles require line if present, else append
  if grep -q 'require("default.hypr.toggles")' "$HYPR_LAND"; then
    sed -i '/require("default.hypr.toggles")/i require("hypr.holyrics")' "$HYPR_LAND"
  else
    echo 'require("hypr.holyrics")' >> "$HYPR_LAND"
  fi
fi

echo "==> Ensuring autostart sets XWayland primary output..."
if ! grep -q 'xrandr --output eDP-1 --primary' "$AUTOSTART"; then
  cat >> "$AUTOSTART" <<'LUA'

hl.on("hyprland.start", function()
  hl.exec_cmd("xrandr --output eDP-1 --primary")
end)
LUA
fi

echo "==> Setting projector scale to 1..."
omarchy hyprland monitor scaling --monitor HDMI-A-1 1 2>/dev/null || true

echo "==> Installing Bebas Neue font (optional)..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -d "$SCRIPT_DIR/fonts/bebas-neue" ]; then
  mkdir -p "$HOME/.local/share/fonts/bebas-neue"
  cp "$SCRIPT_DIR/fonts/bebas-neue/"*.ttf "$SCRIPT_DIR/fonts/bebas-neue/"*.otf "$HOME/.local/share/fonts/bebas-neue/" 2>/dev/null || true
  fc-cache -f
  echo "Bebas Neue installed (if files present)."
else
  echo "Font files not found in repo; skipping."
fi

echo "==> Reloading Hyprland..."
hyprctl reload
echo "Config errors:"
hyprctl configerrors || true

echo "Done. Open Holyrics and test the projection."
