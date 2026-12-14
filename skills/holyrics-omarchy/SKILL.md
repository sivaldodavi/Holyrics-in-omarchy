---
name: holyrics-omarchy
description: Instalar e rodar o Holyrics no Omarchy (Hyprland/Wayland), corrigindo saída primária do XWayland, dependência GTK2, janelas flutuantes e projeção em monitor/projetor secundário. Use ao configurar o Holyrics em um desktop Omarchy/Hyprland.
---

# Holyrics no Omarchy

Esta skill replica um setup funcional do Holyrics no Omarchy (Hyprland, Wayland).

## Quando usar

- Instalar o Holyrics no Omarchy.
- Janelas do Holyrics ficam tiled/desorganizadas no Hyprland.
- A projeção abre no painel do notebook em vez do projetor.
- JavaFX mostra `no suitable pipeline found` / janelas em branco.

## Pré-requisitos

- Omarchy com Hyprland.
- Monitor/projetor secundário conectado em modo **estendido**.
- Instalador do Holyrics baixado (`.run` / AppImage).

## Passos

### 1. Extrair e instalar o Holyrics

```bash
cd ~/Downloads
./Holyrics-linux-setup.run --appimage-extract
cd squashfs-root
./AppRun --mode text --prefix /opt/Holyrics
```

### 2. Instalar GTK2 (dependência do JavaFX 8)

```bash
wget https://archive.archlinux.org/packages/g/gtk2/gtk2-2.24.33-5-x86_64.pkg.tar.zst -O /tmp/gtk2.pkg.tar.zst
sudo pacman -U /tmp/gtk2.pkg.tar.zst
```

### 3. Entrada no menu

Criar `~/.local/share/applications/holyrics.desktop`:

```ini
[Desktop Entry]
Name=Holyrics
Exec=/opt/Holyrics/Holyrics/jre/bin/java -Xmx800m -Xms800m -XX:MaxDirectMemorySize=512m -Dfile.encoding=UTF-8 -Dsun.java2d.d3d=false -jar /opt/Holyrics/Holyrics.jar
Icon=holyrics
Type=Application
Terminal=false
Categories=AudioVideo;
```

### 4. Saída primária do XWayland

Em `~/.config/hypr/autostart.lua`:

```lua
hl.on("hyprland.start", function()
  hl.exec_cmd("xrandr --output eDP-1 --primary")
end)
```

### 5. Escala do projetor

```bash
omarchy hyprland monitor scaling --monitor HDMI-A-1 1
```

### 6. Regras de janela

Criar `~/.config/hypr/holyrics.lua`:

```lua
o.window("Holyrics", { float = true, no_blur = true, opaque = true })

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
```

Carregar em `~/.config/hypr/hyprland.lua`:

```lua
require("hypr.holyrics")
```

### 7. Recarregar e validar

```bash
hyprctl reload
hyprctl configerrors
```

## Verificação

- Janela principal flutuante em `eDP-1`.
- Ao iniciar projeção pública, `Presentation - Public` (e camadas BG) aparecem em `HDMI-A-1` em fullscreen.
- Sem erros de config.

## Solução de problemas

- Projeção no monitor errado: verifique títulos exatos com `hyprctl clients` e adicione padrões faltantes.
- Janelas em branco: instale o GTK2.
- AppImage não roda: extraia antes.
- Imagem do projetor com tamanho errado: defina escala 1.

## Observações

- **App do Holyrics no celular:** O Omarchy ativa o `ufw` por padrão. Libere a rede local para o celular conectar (o Holyrics usa portas fixas e dinâmicas) e, no **App Holyrics (Android)**, acesse **Configurações → IP** se o QR Code não funcionar:
  ```bash
  sudo ufw allow from 192.168.0.0/16 comment "Holyrics mobile app LAN"
  ```

- Janelas Holyrics são forçadas a serem opacas, sem blur e sem bloqueio de tela durante a projeção (`no_blur`, `opaque`, `no_dim`, `no_shadow`, `idle_inhibit = "always"`).

- Janelas auxiliares com título em branco (`" "`) ficam flutuando; escondê-las automaticamente quebrou a inicialização.
- Vídeos AV1 podem exibir tela preta; converta para H.264/AAC.


## Fontes (ex.: Bebas Neue)

O Holyrics usa fontes do sistema (fontconfig). Para usar uma fonte personalizada:

```bash
mkdir -p ~/.local/share/fonts/bebas-neue
cp fonts/bebas-neue/BebasNeue-Regular.ttf ~/.local/share/fonts/bebas-neue/
cp fonts/bebas-neue/BebasNeue-Regular.otf ~/.local/share/fonts/bebas-neue/
fc-cache -f
fc-list | grep -i bebas
```

Depois selecione a fonte no Holyrics. A fonte está em `fonts/bebas-neue/` (licença OFL).
