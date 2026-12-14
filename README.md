# Holyrics no Omarchy (Hyprland / Wayland)

> Faça o **Holyrics** (app de apresentação em JavaFX/X11) funcionar bem no **Omarchy** (Hyprland, Wayland), com **janelas flutuantes** e **projeção em monitor/projetor secundário**.

Este repositório documenta o processo completo, os problemas encontrados e como resolvê-los, além de uma skill replicável.

---

## Sumário

- [Ambiente](#ambiente)
- [Problemas encontrados e por quê](#problemas-encontrados-e-por-quê)
- [Como chegamos às conclusões](#como-chegamos-às-conclusões)
- [Passo a passo do que foi feito](#passo-a-passo-do-que-foi-feito)
- [Arquivos de configuração](#arquivos-de-configuração)
- [Como a projeção funciona agora](#como-a-projeção-funciona-agora)
- [Script de instalação](#script-de-instalação)
- [Conectar o App do Holyrics no celular (Firewall / UFW)](#conectar-o-app-do-holyrics-no-celular-firewall--ufw)
- [Solução de problemas (troubleshooting)](#solução-de-problemas-troubleshooting)
- [Observações e limitações](#observações-e-limitações)
- [Fontes (ex.: Bebas Neue)](#fontes-ex-bebas-neue)
- [Referências](#referências)

---

## Ambiente

- **Sistema:** Arch Linux (Omarchy)
- **Gerenciador de janelas:** Hyprland (Wayland)
- **App:** Holyrics (Java 8 / JavaFX 8, com JRE embutido)
- **Monitor principal:** `eDP-1` (1366x768, painel do notebook)
- **Monitor secundário/projetor:** `HDMI-A-1` (800x600, BenQ PJ), conectado em modo **estendido** (não espelhado)
- **Caminho de instalação:** `/opt/Holyrics`
- **Versão testada:** Holyrics v2.30.0

---

## Problemas encontrados e por quê

### 1. FUSE ausente (`libfuse.so.2`)
O instalador baixado do Holyrics é no estilo AppImage (`.run`). Ao executar diretamente, falhava porque `libfuse.so.2` não estava disponível no sistema.

### 2. JavaFX precisa do GTK2 (`libgtk-x11-2.0.so.0`)
O Holyrics usa JavaFX 8, que depende do GTK2. No Arch moderno o GTK2 não vem instalado por padrão, causando `no suitable pipeline found` e janelas em branco.

### 3. WM tiling vs. app não-tiling
O Holyrics foi feito para gerenciadores não-tiling. No Hyprland, as janelas dele eram gerenciadas pelo tiler, quebrando o layout esperado e a projeção.

### 4. Projeção ia para o monitor errado
A tela pública (projeção) abria no painel do notebook em vez do projetor. Apps X11/XWayland escolhem a saída "primária", que não estava definida corretamente.

### 5. Escala errada no projetor
O monitor do projetor estava com escala `2` por padrão, fazendo a projeção de 800x600 ficar logicamente 400x300 e visualmente errada.

### 6. Janelas auxiliares vazias (800x800) poluíam a área de trabalho
O Holyrics cria várias janelas auxiliares (previews/controles) com título vazio que flutuavam e empilhavam. Tentamos escondê-las automaticamente, mas isso quebrou a inicialização do app, então revertimos (ver [Observações](#observações-e-limitações)).

---

## Como chegamos às conclusões

1. **Identificamos a classe e os títulos das janelas** com `hyprctl clients` depois de abrir o Holyrics. A janela principal tem classe `Holyrics` e título `Holyrics é grátis - v2.30.0`; as de projeção começam com `Presentation -` e `Wallpaper - Public`.

2. **Descobrimos que o XWayland escolhe a saída primária** observando que, sem definir primário, as janelas abriam no monitor errado. Definimos `eDP-1` como primário via `xrandr --output eDP-1 --primary`.

3. **Ajustamos a escala do projetor** ao ver em `hyprctl monitors` que `HDMI-A-1` estava em scale `2`. Mudamos para `1`.

4. **Criamos regras de janela** usando a sintaxe atual do Hyprland (Lua, via `o.window`), forçando float, fullscreen e monitor específico para as janelas de projeção. Validamos com `hyprctl reload` + `hyprctl configerrors`.

5. **Testamos a projeção real** conectando o projetor e verificando em `hyprctl clients` que `Presentation - Public` abriu em `HDMI-A-1` com `fullscreen: 2`.

6. **Tentamos esconder as janelas vazias** (title `^$`) enviando para `special:minimized`, mas isso quebrou a inicialização (a app não abria janela). Revertimos e documentamos a limitação.

---

## Passo a passo do que foi feito

### 1. Extrair o AppImage em vez de instalar FUSE

```bash
cd ~/Downloads
./Holyrics-linux-setup.run --appimage-extract
cd squashfs-root
./AppRun --mode text --prefix /opt/Holyrics
```

### 2. Instalar GTK2 do Arch Linux Archive

```bash
wget https://archive.archlinux.org/packages/g/gtk2/gtk2-2.24.33-5-x86_64.pkg.tar.zst -O /tmp/gtk2.pkg.tar.zst
sudo pacman -U /tmp/gtk2.pkg.tar.zst
```

Isso fornece `/usr/lib/libgtk-x11-2.0.so.0`.

### 3. Criar entrada no menu e ícones

Arquivo `~/.local/share/applications/holyrics.desktop`:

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

Ícones em `~/.local/share/icons` (ex.: `holyrics.png`).

### 4. Definir painel do notebook como saída primária do XWayland

Em `~/.config/hypr/autostart.lua`:

```lua
hl.on("hyprland.start", function()
  hl.exec_cmd("xrandr --output eDP-1 --primary")
end)
```

### 5. Corrigir escala do projetor

```bash
omarchy hyprland monitor scaling --monitor HDMI-A-1 1
```

### 6. Adicionar regras de janela do Hyprland

Arquivo `~/.config/hypr/holyrics.lua`:

```lua
-- Holyrics é um app X11/Java; manter janelas flutuantes para o tiler
-- do Hyprland não gerenciá-las (foi feito para WMs não-tiling).
o.window("Holyrics", { float = true, no_blur = true, opaque = true })

-- Janelas de projeção e wallpaper vão para o projetor (HDMI-A-1) em fullscreen,
-- sem roubar foco, sem blur/dim/sombra e impedindo a tela de apagar/bloquear.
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
hyprctl configerrors   # deve estar vazio
```

---

## Arquivos de configuração

### `~/.config/hypr/holyrics.lua`
Ver acima.

### `~/.config/hypr/autostart.lua` (trecho relevante)
```lua
hl.on("hyprland.start", function()
  hl.exec_cmd("xrandr --output eDP-1 --primary")
end)
```

### `~/.config/hypr/hyprland.lua` (linha relevante)
```lua
require("hypr.holyrics")
```

---

## Como a projeção funciona agora

1. A janela principal do Holyrics fica flutuante em `eDP-1`.
2. Ao iniciar uma projeção pública, o Holyrics cria janelas cujos títulos começam com `Presentation -` (ex.: `Presentation - Public`, `Presentation - Video BG Layer 1`, `Presentation - Video BG Layer 1 - Color Base`).
3. As regras acima capturam esses títulos e forçam:
   - float,
   - fullscreen,
   - abertura em `HDMI-A-1`,
   - sem animação e sem roubar foco.
4. A janela `Wallpaper - Public` (fundo) é tratada igual.

Resultado: a projeção cai no projetor em tela cheia, enquanto a janela de controle permanece no notebook.

---

## Script de instalação

O script `install.sh` está disponível na raiz do repo para automatizar os passos. Execute:

```bash
chmod +x install.sh
./install.sh
```

Se as suas saídas de vídeo tiverem outros nomes, você pode sobrescrever via variáveis de ambiente:

```bash
PRIMARY_OUTPUT=eDP-1 PROJECTOR_OUTPUT=HDMI-A-1 ./install.sh
```

O script instala o GTK2 (se faltar), copia o ícone e cria a entrada desktop, configura as regras do Hyprland (incluindo `idle_inhibit = "always"` na projeção) e ajusta a escala do projetor. Revise-o antes de rodar.

---

## Conectar o App do Holyrics no celular (Firewall / UFW)

O Omarchy vem com o firewall **UFW** ativo por padrão bloqueando conexões de entrada. Por isso, ao tentar conectar o aplicativo no celular, ele não consegue se comunicar com o computador.

Além disso, o Holyrics (`java`) abre portas fixas (`3777`, `3888`, `4888`, `28770` TCP e `3808`, `4808` UDP) **e** portas dinâmicas a cada inicialização. A forma mais prática e segura de liberar sem desativar o firewall para a internet é permitir conexões vindas apenas da sua rede local (LAN):

```bash
# Exemplo para redes 192.168.x.x (verifique sua faixa antes com: ip -4 -brief addr show)
# Outras redes podem usar 10.0.0.0/8 ou 172.16.0.0/12
sudo ufw allow from 192.168.0.0/16 comment "Holyrics mobile app LAN"
sudo ufw status
```

> **Importante:** O IP do computador e a faixa da rede **variam conforme o roteador/Wi-Fi** (nem todo mundo terá o mesmo IP ou faixa `192.168.x.x`). Sempre confira seu IP/sub-rede atual com `ip -4 -brief addr show` e, se quiser restringir mais a regra do UFW, libere apenas a sub-rede exata da sua interface (por exemplo, `192.168.18.0/24` ou `10.0.0.0/24`).

Depois de liberar o UFW, para conectar pelo celular (sem depender do QR Code):
1. No **App Holyrics (Android)**, vá em **Configurações → IP** (vai aparecer o IP do servidor na rede atual para conectar).
2. Certifique-se de que o celular e o notebook estão no mesmo Wi-Fi (sem *Client/AP Isolation* ativado no roteador).

---

## Solução de problemas (troubleshooting)

- **Projeção ainda abre no painel do notebook**  
  Verifique o título exato da janela: `hyprctl clients | grep -i presentation`. Se aparecer um padrão novo, adicione em `holyrics.lua` (ex.: `title = "Novo Título.*"`).

- **`no suitable pipeline found` / janelas em branco**  
  GTK2 ausente. Instale conforme passo 2.

- **AppImage não roda (`libfuse.so.2`)**  
  Extraia-o (`--appimage-extract`) e rode o instalador extraído, como no passo 1.

- **Imagem do projetor muito pequena/grande**  
  Verifique a escala: `hyprctl monitors`. Defina `1` para `HDMI-A-1`.

- **Erros de config após editar**  
  Rode `hyprctl reload` e depois `hyprctl configerrors`, corrigindo as linhas apontadas.

- **Janelas auxiliares 800x800 poluindo a área de trabalho**  
  São previews/controles do Holyrics cujo título no `hyprctl clients` aparece como um espaço (`" "`). Tentamos escondê-las automaticamente, mas isso quebrou a inicialização, então revertimos. Minimize/feche manualmente se precisar.

- **Janela transparente/desfocada aparecendo**  
  O Omarchy aplica blur/opacity globalmente. Adicionamos `no_blur = true` e `opaque = true` nas regras do Holyrics para evitar janelas semitransparentes/desfocadas.

---

## Observações e limitações

- O setup assume que o projetor está conectado como `HDMI-A-1` em modo estendido. Se usar outra saída, ajuste `monitor = "HDMI-A-1"` em `holyrics.lua`.
- As janelas auxiliares com título vazio ficam flutuando porque escondê-las automaticamente quebrou a inicialização. Uma abordagem mais segura (por tamanho ou via listener de eventos) pode ser adicionada no futuro.
- Janelas Holyrics são forçadas a serem opacas e sem blur (`no_blur`, `opaque`) para evitar o efeito de transparência do Omarchy.
- Vídeos AV1 podem exibir tela preta no Holyrics; converter para H.264/AAC pode ser necessário.


## Fontes (ex.: Bebas Neue)

O Holyrics usa as fontes instaladas no sistema (via fontconfig). Para usar uma fonte personalizada (ex.: **Bebas Neue**), instale-a no usuário:

```bash
mkdir -p ~/.local/share/fonts/bebas-neue
cp fonts/bebas-neue/BebasNeue-Regular.ttf ~/.local/share/fonts/bebas-neue/
cp fonts/bebas-neue/BebasNeue-Regular.otf ~/.local/share/fonts/bebas-neue/
fc-cache -f
fc-list | grep -i bebas   # deve listar "Bebas Neue"
```

Depois, no Holyrics, selecione a fonte **Bebas Neue** nas configurações de texto/projeção. O JavaFX 8 (usado pelo Holyrics) lê as fontes via fontconfig, então basta a fonte estar instalada no sistema.

O arquivo da fonte está em `fonts/bebas-neue/` (licença OFL). Consulte `fonts/bebas-neue/OFL.txt`.


---

## Referências

- Hyprland Window Rules: https://wiki.hypr.land/Configuring/Basics/Window-Rules/
- Omarchy: https://omarchy.org
- Holyrics: https://www.holyrics.com
