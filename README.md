# Hyprland · Midnight Violet

Dotfiles personales de Hyprland sobre Arch Linux / CachyOS, con una paleta
violeta oscura ("Midnight Violet"). Configuración en Lua para Hyprland, Waybar,
swaync, Rofi, wlogout, fish + Starship, Kitty, Dolphin/KDE, Firefox, capturas y
clips con `gpu-screen-recorder`. Se instalan con GNU Stow y un `install.sh`
idempotente.

`Arch / CachyOS` · `Hyprland (config Lua)` · `GNU Stow`

## Paleta

| Color | Hex | Dónde se usa |
| --- | --- | --- |
| base | `#14111f` | Fondo de Waybar, Rofi, Firefox, swaync, tema KDE, `about:newtab` |
| window | `#181425` | Barra de navegación y paneles de Firefox, fondo de ventanas KDE |
| surface | `#221c33` | Contenedores de Waybar (red, volumen, mpris…), Rofi, pestaña activa, botones KDE |
| border | `#352b4d` | Bordes de ventanas inactivas, bordes de Waybar/Rofi/swaync, hover de módulos, textos inactivos |
| text | `#e6def5` | Texto principal en Waybar, Rofi, Firefox y KDE |
| muted | `#9a8fb5` | Texto secundario, workspaces inactivos, CPU/RAM, placeholders |
| accent | `#b48cff` | Acento principal: borde degradado, módulos activos, selección Rofi, workspace activo, foco KDE |
| accent2 | `#79b8ff` | Segundo color del borde degradado, directorio en Starship, acento de popups de Waybar |
| urgent | `#e88791` | Workspaces urgentes, indicador de replay activo, alertas de disco |

Definida en `waybar/.config/waybar/style.css`, `rofi/.config/rofi/themes/midnight-violet.rasi`,
`firefox/chrome/userChrome.css`, `swaync/.config/swaync/style.css`,
`kde/.local/share/color-schemes/MidnightViolet.colors` y `hypr/.config/hypr/hyprland.lua`.

## Qué incluye

### Hyprland (`hypr/.config/hypr/hyprland.lua`)
- Config nativa en Lua: `hl.config`, `hl.bind`, `hl.window_rule`, etc.
- **Bordes** de 2 px con degradado `#b48cff` → `#79b8ff` a 45° en la ventana activa e inactivo `#352b4d`.
- **Sombras** (range 20, `0x99000000` activa / `0x55000000` inactiva), **blur** (size 6, 3 passes, vibrancy 0.1696), rounding 12.
- **Animaciones** activas con curvas bezier propias (`easeOutQuint`, `md3Decel`, `softOut`…) y un spring `easy`; workspaces con slide, `specialWorkspace` con slide vertical.
- Layout dwindle (`preserve_split`), master y scrolling configurados; gesto de 3 dedos horizontal para cambiar workspace.
- **Monitores**: `DP-2` (LG UltraGear, 2560x1440@180, posición 0x0) y `HDMI-A-1` (Samsung, 1440x900@60, posición 2560x0).
- **Workspaces sincronizados**: `DP-2` usa 1–10 y `HDMI-A-1` usa 11–20; al cambiar 1–10 en un monitor se cambia el par (N / N+10) en el otro. Si el foco está en el Samsung, el teclado usa 11–20.
- **Reglas de ventanas**: ignora maximize (`suppress-maximize-events`), arregla drags de XWayland, blur para Rofi, popups de `hyprland-run`, pavucontrol y popups GTK de Waybar (`io.local.Waybar*`) como flotantes a la derecha; Spotify en `special:music` flotante centrado (1280x760); Discord y Fluxer en el workspace 11 (HDMI-A-1); World of Warcraft forzado a fullscreen real en el workspace 2 de `DP-2` (regla por clase `wow(.exe)?` y por título `World of Warcraft`).
- **Autostart**: swaync, waybar, hyprpaper, Discord, fluxer, `music-toggle --background` y `clip-replay start` (cada uno solo si no está corriendo).
- Variables de entorno: cursor Bibata-Modern-Classic (24), `WLR_NO_HARDWARE_CURSORS=1` y `cursor.no_hardware_cursors=true` para que se vea el mouse por RustDesk.
- `hyprpaper.conf`: wallpaper a pantalla completa (`cover`) en ambos monitores, IPC activo. `xdph.conf`: screencopy con token por defecto y picker propio para RustDesk.

### Waybar (`waybar/.config/waybar/`)
Barra superior de 36 px, fondo `#14111f` al 96 %, borde y esquinas redondeadas.

- **Izquierda**: botón de apagado (`custom/power`, abre wlogout) y workspaces (1–10 en DP-2, 11–20 en HDMI-A-1, mostrados como 1–10 en cada monitor).
- **Centro**: reloj (`HH:MM`; click alterna a `dd/mm · HH:MM`, tooltip con calendario) y `mpris` de Spotify (título – artista; click: play/pausa; rueda arriba/abajo: anterior/siguiente; click derecho: `music-toggle`).
- **Derecha**: `cpu` (click: popup de procesos por CPU), `memory` (click: popup de procesos por RAM), `custom/disks` (uso de `/`; click: popup de discos), `network`, `pulseaudio` (click: abre/cierra pavucontrol; click derecho: mute; rueda: volumen), `custom/replay` (estado del replay; click: encender/apagar), `custom/screenshot` (click: región; click derecho: pantalla completa), `custom/notifications` (click: panel de notificaciones; click derecho: no molestar) y `tray`.
- Popups GTK propios en `waybar/scripts/`: `disks.py` (estado de discos, solo lectura) y `procs.py` (top 15 programas por CPU o por RAM).
- `screenshot.sh` captura región (`slurp`) o pantalla completa (`grim`) en `~/Imágenes/Capturas/`, la guarda en PNG y la copia al portapapeles con `wl-copy` (con lock para evitar capturas dobles).

### Notificaciones: swaync (`swaync/.config/swaync/`)
Centro de notificaciones a la derecha, con título, botón "Limpiar", switch "No molestar" y agrupación de notificaciones. Estilo propio sobre la hoja base de swaync, con overrides de la paleta.

### Menús y sesión
- **Rofi** (`rofi/.config/rofi/`): modos drun/run/window con iconos de Papirus-Dark-Color, tema `midnight-violet.rasi` (640 px, borde violeta, selección `#b48cff`).
- **wlogout** (`wlogout/.config/wlogout/`): cerrar sesión (`hyprctl dispatch 'hl.dsp.exit()'`), suspender, reiniciar y apagar; iconos tomados de `~/.local/share/wlogout/icons/` (no versionados).

### Shell y terminal
- **fish** (`fish/.config/fish/`): sourcea la config de CachyOS, suma `~/.local/bin` y `~/.opencode/bin` al PATH e inicializa Starship. Funciones: `open` (abre rutas con `xdg-open` sin bloquear la terminal) y `pengvin-gui` (lanza PengVIn con su toolchain Rust propio).
- **Starship** (`starship/.config/starship.toml`): prompt con SO (símbolo Arch/CachyOS), usuario, directorio (hasta 3 niveles), git branch/status, versiones de Python/Node/Rust/Go, duración de comando (>2 s) y carácter `❯`.
- **Kitty**: sin cambios versionados; el paquete no incluye config de kitty.

### Escritorio, tema e íconos
- **KDE/Dolphin**: esquema de colores `MidnightViolet` (`kde/.local/share/color-schemes/MidnightViolet.colors`) aplicado a Dolphin, kdeglobals, widgetStyle Breeze e íconos Papirus-Dark-Color.
- **Íconos** (`icons/.local/share/icons/Papirus-Dark-Color/`): derivado propio de Papirus-Dark con íconos de mimetypes recoloreados (texto, scripts, binarios, ejecutables, backups) en 10 tamaños. Ver `LICENSE` y `NOTICE` dentro de la carpeta.
- **Cursor** (`cursor/.icons/default/index.theme`): hereda de `Bibata-Modern-Classic`.
- **GTK** (`gtk/.config/gtk-3.0` y `gtk-4.0`): tema oscuro, íconos Papirus-Dark-Color, cursor Bibata-Modern-Classic tamaño 24.
- **Spotify** (`spotify/.config/spotify-launcher.conf`): flags de Ozone/Wayland; la app se usa como scratchpad flotante `special:music`.
- **Firefox** (`firefox/`): `user.js` activa `userChrome.css`/`userContent.css`, pestañas en la barra de título y modo oscuro; `userChrome.css` pinta toda la interfaz con la paleta Midnight Violet y oculta los botones de ventana (los maneja Hyprland). Se enlaza al perfil por defecto con `install.sh`, no con Stow.
- **Clips** (`scripts/.local/bin/clip-replay`): replay de los últimos 30 s con `gpu-screen-recorder` (60 fps, H.264, RAM, audio del micrófono G635 si existe) y guardado en `~/Vídeos/Clips`.

## Atajos de teclado

`Super` es la tecla Windows/Logo.

| Atajo | Acción |
| --- | --- |
| `Super + Q` | Abrir Kitty |
| `Super + C` | Cerrar ventana |
| `Super + M` | Salir de Hyprland (`hyprshutdown` o `hyprctl dispatch exit`) |
| `Super + E` | Abrir Dolphin |
| `Super + V` | Alternar ventana flotante |
| `Super + R` | Abrir Rofi (drun) |
| `Super + P` | Alternar pseudotile |
| `Super + J` | Alternar split (dwindle) |
| `Super + ← / → / ↑ / ↓` | Mover el foco en esa dirección |
| `Super + 1..9, 0` | Cambiar al workspace N en DP-2 y N+10 en HDMI-A-1 (pares sincronizados) |
| `Super + Shift + 1..9, 0` | Mover la ventana activa al workspace del par (sin seguir) |
| `Super + S` | Mostrar/ocultar scratchpad `special:magic` |
| `Super + Shift + S` | Mover ventana al scratchpad `special:magic` |
| `Super + rueda abajo / arriba` | Siguiente / anterior par de workspaces |
| `Super + clic izquierdo (arrastrar)` | Mover ventana |
| `Super + clic derecho (arrastrar)` | Redimensionar ventana |
| `Super + Shift + N` | Mostrar/ocultar panel de notificaciones (swaync) |
| `Super + Shift + M` | Abrir/ocultar Spotify (scratchpad `special:music`) |
| `Super + +` / `Super + KP_Add` | Siguiente canción (Spotify, o cualquier reproductor) |
| `Super + -` / `Super + KP_Subtract` | Canción anterior |
| `Print` | Captura de región (guardar + copiar) |
| `Shift + Print` | Captura de pantalla completa (guardar + copiar) |
| `Alt + F10` | Guardar clip de los últimos 30 s |
| `XF86AudioRaiseVolume` / `LowerVolume` | Subir / bajar volumen 5 % (wpctl) |
| `XF86AudioMute` | Silenciar salida |
| `XF86AudioMicMute` | Silenciar micrófono |
| `XF86MonBrightnessUp` / `Down` | Subir / bajar brillo 5 % (brightnessctl) |
| `XF86AudioNext` / `Prev` / `Play` / `Pause` | Control de reproductor (playerctl) |
| 3 dedos horizontal | Cambiar de workspace (gesto) |

## Scripts

### `scripts/.local/bin/` (paquete Stow `scripts`)

| Script | Qué hace |
| --- | --- |
| `clip-replay` | Replay tipo ShadowPlay con `gpu-screen-recorder` (30 s en RAM, 60 fps, H.264, monitores DP-2, audio `default_output` + micrófono cuyo nombre contenga "G635", si no `default_input`, guarda en `~/Vídeos/Clips` con callback `clip-saved`). Subcomandos: `start`, `stop`, `toggle`, `save` (envía SIGUSR1; si está apagado notifica "Replay apagado") y `status` (JSON para Waybar). PID en `$XDG_RUNTIME_DIR/clip-replay.pid`, log en `~/.cache/clip-replay.log`. |
| `clip-saved` | Invocado por `gpu-screen-recorder` al guardar un clip; muestra notificación "Clip guardado" con el nombre del archivo. |
| `music-toggle` | Abre u oculta Spotify en el scratchpad `special:music`. Si no hay ventana la lanza con `spotify-launcher` y espera hasta 30 s. Con `--background` la inicia oculta sin togglear el scratchpad (autostart). |
| `dolphin-open` | Abre Dolphin desacoplado de la terminal (`setsid -f`). |
| `rustdesk-screen-picker` | Picker de pantalla para RustDesk/xdg-desktop-portal-hyprland (`XDPH_OUTPUT_SHARING_LIST`): elige DP-2 si está listado, si no HDMI-A-1. Registra cada llamada en `/tmp/xdph-picker.log`. |
| `wayvnc-fallback.sh` | VNC de respaldo: escucha solo en `127.0.0.1:5900` (acceso por túnel SSH), detecta `XDG_RUNTIME_DIR` y `WAYLAND_DISPLAY`. |
| `quiverlauncher` | Lanza `~/QuiverLauncher/QuiverLauncher-linux-x64.AppImage`; si `/dev/fuse` no existe usa `--appimage-extract-and-run`. |
| `swaync`, `swaync-client`, `grim`, `slurp`, `wl-copy`, `wl-paste` | Wrappers: usan el binario del sistema (`/usr/bin/...`) si existe; si no, caen a la copia local de `~/.local/share/waybar-tools/` (con `LD_LIBRARY_PATH` y, para swaync, `XDG_CONFIG_DIRS`/`GSETTINGS_SCHEMA_DIR`). `swaync` además fuerza `--skip-system-css` con el `config.json` y `style.css` del usuario. |

### `waybar/.config/waybar/scripts/`
- `disks.py`: `--status` emite el JSON de uso de `/` para Waybar; sin argumentos abre un popup GTK de solo lectura con todas las unidades y particiones (modelo, tamaño, montaje, uso) que se refresca cada 10 s.
- `procs.py`: popup GTK con top 15 de programas agrupados por uso de CPU (`cpu`, deltas de `/proc/stat`) o de RAM (`mem`, PSS de `smaps_rollup`), refresco cada 2 s. `--dump` imprime el top por consola.
- `screenshot.sh`: `region` (usa `slurp`) o `full` (`grim`), guarda en `~/Imágenes/Capturas/` (o el directorio de `xdg-user-dir PICTURES`), copia al portapapeles con `wl-copy` y notifica. Usa `flock` para evitar ejecuciones simultáneas.

### `hypr/.config/hypr/scripts/`
- `workspace-sync.sh`: versión antigua/en CLI de la sincronización de workspaces (1–5): `switch` enfoca el par LG/Samsung y restaura el foco; `move` mueve la ventana activa. La lógica principal hoy está en `hyprland.lua`; el script queda como utilidad.

## Estructura del repo

Cada carpeta de primer nivel (salvo `firefox/` y los archivos de raíz) es un
paquete Stow cuyo contenido refleja rutas relativas a `$HOME`:

```
hypr/       -> ~/.config/hypr/{hyprland.lua,hyprpaper.conf,xdph.conf,scripts/workspace-sync.sh}
waybar/     -> ~/.config/waybar/{config.jsonc,style.css,scripts/{disks.py,procs.py,screenshot.sh}}
swaync/     -> ~/.config/swaync/{config.json,style.css}
wlogout/    -> ~/.config/wlogout/{layout,style.css}
rofi/       -> ~/.config/rofi/{config.rasi,themes/midnight-violet.rasi}
fish/       -> ~/.config/fish/{config.fish,functions/{open,pengvin-gui}.fish}
starship/   -> ~/.config/starship.toml
gtk/        -> ~/.config/gtk-3.0/settings.ini y ~/.config/gtk-4.0/settings.ini
spotify/    -> ~/.config/spotify-launcher.conf
kde/        -> ~/.local/share/color-schemes/MidnightViolet.colors
icons/      -> ~/.local/share/icons/Papirus-Dark-Color/ (+ LICENSE y NOTICE)
cursor/     -> ~/.icons/default/index.theme
scripts/    -> ~/.local/bin/{clip-replay,clip-saved,music-toggle,dolphin-open,
               rustdesk-screen-picker,wayvnc-fallback.sh,quiverlauncher,
               swaync,swaync-client,grim,slurp,wl-copy,wl-paste}
firefox/    -> NO es paquete Stow: user.js y chrome/{userChrome,userContent}.css
               se enlazan al perfil por defecto de Firefox (lo hace install.sh)
```

Archivos de raíz: `install.sh` (verificador/aplicador), `packages.txt`
(paquetes de repos oficiales/CachyOS), `packages-aur.txt` (hoy vacío),
`.gitignore`, `LICENSE` y este `README.md`. No forman parte de los dotfiles y
están ignorados por git: `.bfx/`, `bf1943-server/` y `_legacy/`.

## Instalación en una PC nueva

Requisitos: Arch Linux o CachyOS con red, `git`, `curl` y `stow` (se puede
instalar desde `packages.txt`).

```bash
git clone https://github.com/Raptorbk45/hyprland-midnight-violet ~/hyprlandconfig
cd ~/hyprlandconfig

./install.sh check              # diagnostica sin modificar nada
./install.sh apply --dry-run    # muestra qué haría (no ejecuta nada)
./install.sh apply              # aplica
```

Qué hace `install.sh`:
- `check`: verifica paquetes de `packages.txt` (errores) y `packages-aur.txt` (avisos), que `stow` esté instalado, el estado de cada archivo de cada paquete en `$HOME` (enlazado / por crear / en conflicto), fuentes (MesloLGS Nerd Font), Papirus-Dark y cursor Bibata, el perfil por defecto de Firefox y sus symlinks, los ajustes KDE (`kdeglobals`, `dolphinrc`, `kcminputrc`), los de `gsettings`, la presencia del wallpaper y un resumen de errores/avisos.
- `apply` (8 pasos): 1) instala faltantes con `sudo pacman -S --needed` (pregunta antes) y avisa los AUR; 2) mueve todo archivo existente que no sea symlink al repo a `~/.local/state/dotfiles-backup/<timestamp>/<ruta>`; 3) aplica `stow --no-folding --restow` de todos los paquetes; 4) enlaza `user.js` y `chrome/` en el perfil por defecto de Firefox; 5) aplica ajustes KDE (`kwriteconfig6`, `plasma-apply-colorscheme`) y GTK (`gsettings`); 6) crea `~/Vídeos/Clips`; 7) si falta `~/Imágenes/Wallpapers/wow-noche.jpg` lo descarga con `curl` (si falla, avisa sin abortar); 8) recarga Hyprland (`hyprctl reload`) y señaliza Waybar (`SIGUSR2`) si hay sesión activa.

Tras aplicarlo, reiniciá la sesión o recargá Hyprland/Waybar. `apply` es
idempotente.

## Uso diario

- **Editar y guardar cambios**: los archivos vivos son symlinks al repo, así que
  editás directo en `~/hyprlandconfig/...` y versionás con
  `git add -A && git commit -m "..." && git push`.
- **Agregar un archivo nuevo a un paquete**: copialo a la ruta equivalente
  dentro del paquete (por ejemplo `cp ~/.config/waybar/nuevo.conf
  waybar/.config/waybar/`), verificá que no sea un backup ni tenga secretos y
  corré `stow --no-folding --restow waybar` (o `./install.sh apply`). Revisá si
  el archivo necesita estar en `packages.txt` o `.gitignore`.
- **Agregar un paquete nuevo**: creá `<paquete>/<ruta relativa a $HOME>`,
  sumá `<paquete>` al array `PKGS` de `install.sh`, documentalo acá y corré
  `./install.sh check` / `./install.sh apply`.

## Cosas que NO se versionan

- **Wallpaper**: `~/Imágenes/Wallpapers/wow-noche.jpg` se descarga de
  wallhaven (`https://w.wallhaven.cc/full/28/wallhaven-287eg9.jpg`) en
  `install.sh apply`; el arte es de Blizzard y propiedad de sus autores, por eso
  no se redistribuye. Podés poner tu propio fondo y ajustar
  `hypr/.config/hypr/hyprpaper.conf`.
- **Sesiones y credenciales**: sesión de Spotify, Discord, Fluxer, perfil
  completo de Firefox (contraseñas, historial, cookies, extensiones). Solo se
  versionan `firefox/user.js` y `firefox/chrome/`. `.gitignore` excluye
  `*cookie*`, `*credential*`, `*token*`, `*.sqlite`, `.env`, `fish_variables`.
- **`~/.local/share/waybar-tools/`**: copia local de binarios (swaync, grim,
  slurp, wl-clipboard) usada como fallback por los wrappers de
  `scripts/.local/bin/`.
- **`~/.local/share/wlogout/icons/`**: PNGs de terceros del paquete `wlogout`
  (verificado: idénticos byte a byte a `/usr/share/wlogout/icons/`); no se
  versionan, se referencian por ruta absoluta en `wlogout/style.css`.
- **Imágenes en general** (`*.jpg`, `*.jpeg`, `*.png`, `*.webp`): ignoradas por
  git, salvo lo que esté bajo `docs/`.
- **Otros**: backups (`.local/state/dotfiles-backup/`), `~/QuiverLauncher/`,
  `~/.local/share/PengVIn/`, binarios ELF locales, archivos `.bak`/`.disabled`.

## Rutas absolutas a ajustar si tu usuario no es `emilianolx`

Estos archivos no expanden `~`/`$HOME`, así que tienen `/home/emilianolx` fijo:

| Archivo | Ruta absoluta |
| --- | --- |
| `hypr/.config/hypr/hyprpaper.conf` | `path = /home/emilianolx/Imágenes/Wallpapers/wow-noche.jpg` |
| `hypr/.config/hypr/xdph.conf` | `custom_picker_binary = /home/emilianolx/.local/bin/rustdesk-screen-picker` |
| `swaync/.config/swaync/config.json` | `"$schema": "/home/emilianolx/.local/share/waybar-tools/etc/xdg/swaync/configSchema.json"` |
| `wlogout/.config/wlogout/style.css` | 6 `url("/home/emilianolx/.local/share/wlogout/icons/*.png")` (`lock`, `logout`, `suspend`, `hibernate`, `shutdown`, `reboot`) |

El resto (`fish`, `quiverlauncher`, wrappers, `hyprland.lua`) usa `$HOME`.
`pengvin-gui.fish` y `quiverlauncher` asumen `~/victorylinux/.toolchain` y
`~/QuiverLauncher/` respectivamente.

## Notas de hardware

- **Monitores**: `DP-2` = LG UltraGear 2560x1440@180 (principal, 0x0,
  workspaces 1–10) y `HDMI-A-1` = Samsung 1440x900@60 (secundario, 2560x0,
  workspaces 11–20). Si cambiás los monitores, editá los `hl.monitor({...})`,
  los `hl.workspace_rule`, `hyprland.lua` (función `switchWorkspacePair`,
  `workspaceTarget`, regla de chat/workspace 11 y WoW), `waybar/config.jsonc`
  (`persistent-workspaces`), `clip-replay` (`-w DP-2`), `rustdesk-screen-picker`
  y `hyprpaper.conf`.
- **Micrófono**: `clip-replay` busca una fuente de `pactl list sources short`
  cuyo nombre contenga `G635` (Logitech G635). Con otro micrófono editá el
  patrón o usá `default_input`.
- **GPU AMD**: `clip-replay` codifica con `gpu-screen-recorder -k h264`
  (VAAPI en AMD); no hay configuración extra en los dotfiles.
- **RustDesk**: `WLR_NO_HARDWARE_CURSORS=1`, `cursor.no_hardware_cursors=true`,
  `xdph.conf` con `allow_token_by_default = true` y picker propio; VNC de
  respaldo con `wayvnc-fallback.sh` (solo localhost, por túnel SSH).

## Solución de problemas

- **Waybar no carga o se ve mal**: corré `waybar` en una terminal para ver el
  error; probá `pkill -SIGUSR2 -x waybar` para recargar.
- **Errores de configuración de Hyprland**: `hyprctl configerrors`.
- **No aparecen notificaciones**: `pgrep -a swaync` (debe estar corriendo con
  `--skip-system-css`); si no, `~/.local/bin/swaync` y revisá el log.
- **Firefox no toma el estilo**: verificá en `about:config` que
  `toolkit.legacyUserProfileCustomizations.stylesheets` sea `true` (lo pone
  `user.js`) y que `user.js` y `chrome/` del perfil sean symlinks al repo
  (`./install.sh check`).
- **Clips sin micrófono**: `pactl list sources short` y confirmá que el nombre
  de la fuente coincide con el patrón (`G635`), o editá `clip-replay`.
- **Wallpaper no se descarga**: `curl -fL -A "Mozilla/5.0" -o
  ~/Imágenes/Wallpapers/wow-noche.jpg https://w.wallhaven.cc/full/28/wallhaven-287eg9.jpg`,
  o poné tu propio fondo y ajustá `hyprpaper.conf`.
- **Permisos/portapapeles**: los wrappers de `scripts/.local/bin` prefieren el
  binario del sistema; si algo falla, `sudo pacman -S swaync grim slurp
  wl-clipboard` y recargá la sesión.

## Créditos y licencias

- **Papirus Icon Theme** (https://github.com/PapirusDevelopmentTeam/papirus-icon-theme),
  © Papirus Development Team, GPL-3.0. `icons/.local/share/icons/Papirus-Dark-Color/`
  es un derivado (íconos de mimetypes recoloreados) y hereda de Papirus-Dark;
  ver `LICENSE` y `NOTICE` en esa carpeta.
- **KDE Breeze** (`BreezeDark.colors`), © KDE Developers, LGPL-2.0-or-later
  (paquete `breeze`). `MidnightViolet.colors` deriva de ese esquema.
- **swaync** (https://github.com/ErikReider/SwayNotificationCenter), © Erik
  Reider, GPL-3.0-only. `swaync/style.css` parte de la hoja de estilo por
  defecto de swaync.
- **Bibata Cursor Theme** (paquete `bibata-cursor-theme`, GPL-3.0-or-later), de
  donde proviene la familia `Bibata-Modern-Classic` (no se versiona el tema,
  solo el `index.theme` que lo hereda).
- **wlogout** (iconos PNG en `~/.local/share/wlogout/icons/`, no versionados),
  **Hyprland**, **Waybar**, **Rofi**, **Starship**, **fish**, **Kitty**,
  **Firefox**, **gpu-screen-recorder**, **Noto Sans / FontAwesome / MesloLGS
  Nerd Font**: cada uno bajo su propia licencia de código abierto.
- **Licencia del repositorio**: los archivos propios (configuración, scripts,
  `install.sh`) se publican bajo **GPL-3.0** (ver `LICENSE`). Los archivos
  derivados mantienen la licencia de su origen: Papirus (GPL-3.0), KDE Breeze
  (LGPL-2.0-or-later), estilo base de swaync (GPL-3.0-only).
