#!/usr/bin/env bash
# Instalador de dotfiles con GNU Stow (Hyprland / CachyOS).
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
PKGS=(hypr waybar swaync wlogout rofi fish starship gtk spotify kde icons cursor scripts)
BACKUP_BASE="$HOME/.local/state/dotfiles-backup"
TS="$(date +%Y%m%d-%H%M%S)"

if [ -t 1 ]; then
    RED=$'\e[31m'; GREEN=$'\e[32m'; YELLOW=$'\e[33m'; BOLD=$'\e[1m'; NC=$'\e[0m'
else
    RED=''; GREEN=''; YELLOW=''; BOLD=''; NC=''
fi

ERRORS=0
WARNINGS=0
DRY_RUN=0

ok()    { printf '%s✅ %s%s\n' "$GREEN" "$*" "$NC"; }
warn()  { printf '%s⚠️  %s%s\n' "$YELLOW" "$*" "$NC"; WARNINGS=$((WARNINGS + 1)); }
err()   { printf '%s❌ %s%s\n' "$RED" "$*" "$NC"; ERRORS=$((ERRORS + 1)); }
title() { printf '\n%s== %s ==%s\n' "$BOLD" "$*" "$NC"; }

usage() {
    cat <<EOF
Uso: ./install.sh <comando> [opciones]

Comandos:
  check              Verifica paquetes, stow, destinos, fuente/tema/cursor,
                     Firefox y ajustes KDE/gsettings. No modifica nada.
  apply [--dry-run]  Instala faltantes, respalda archivos existentes, aplica
                     stow, enlaza Firefox, ajusta KDE/gsettings y recarga.
                     Con --dry-run solo imprime las acciones.
  help               Muestra esta ayuda.

Paquetes Stow: ${PKGS[*]}
EOF
}

# Lista paquetes de un archivo (uno por línea, ignora comentarios y vacías).
file_packages() {
    local f="$1" line
    [ -f "$f" ] || return 0
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line%%#*}"
        line="${line#"${line%%[![:space:]]*}"}"
        line="${line%"${line##*[![:space:]]}"}"
        [ -n "$line" ] && printf '%s\n' "$line"
    done < "$f"
}

# Paquetes de un archivo que no están instalados.
missing_pkgs() {
    local p
    while IFS= read -r p; do
        [ -n "$p" ] || continue
        if ! pacman -Q "$p" >/dev/null 2>&1; then
            printf '%s\n' "$p"
        fi
    done < <(file_packages "$1")
}

# Rutas relativas a \$HOME de los archivos de un paquete stow.
stow_files() {
    local root="$REPO/$1"
    [ -d "$root" ] || return 0
    (cd "$root" && find . -type f -printf '%P\n' | sort)
}

# ¿El destino es un symlink que apunta al archivo del repo?
is_repo_link() {
    local target="$1" src="$2"
    [ -L "$target" ] || return 1
    [ "$(readlink -f -- "$target" 2>/dev/null || true)" = "$(readlink -f -- "$src" 2>/dev/null || true)" ]
}

# Lee una clave INI con kreadconfig6 si existe; si no, con awk.
ini_get() {
    local file="$1" group="$2" key="$3"
    [ -f "$file" ] || return 0
    awk -v grp="$group" -v key="$key" '
        /^\[.*\]$/ { cur = substr($0, 2, length($0) - 2); next }
        cur == grp && index($0, key "=") == 1 { print substr($0, length(key) + 2); exit }
    ' "$file"
}

kde_get() {
    local file="$1" group="$2" key="$3"
    if command -v kreadconfig6 >/dev/null 2>&1; then
        kreadconfig6 --file "$file" --group "$group" --key "$key" 2>/dev/null || true
    else
        ini_get "$file" "$group" "$key"
    fi
}

# Detecta el perfil por defecto de Firefox (installs.ini / profiles.ini).
firefox_default_profile() {
    local base candidate path
    for base in "$HOME/.config/mozilla/firefox" "$HOME/.mozilla/firefox"; do
        [ -d "$base" ] || continue
        if [ -f "$base/installs.ini" ]; then
            candidate="$(awk -F= '/^Default=/{print $2; exit}' "$base/installs.ini" | tr -d '\r')"
            if [ -n "$candidate" ] && [ -d "$base/$candidate" ]; then
                printf '%s\n' "$base/$candidate"
                return 0
            fi
        fi
        if [ -f "$base/profiles.ini" ]; then
            candidate="$(awk -F= '
                /^\[/ {
                    if (inp && def == 1 && path != "") { print path; found = 1; exit }
                    inp = ($0 ~ /^\[Profile[0-9]+\]/) ? 1 : 0
                    def = 0; path = ""
                    next
                }
                inp && $1 == "Path" { path = $2 }
                inp && $1 == "Default" && $2 == "1" { def = 1 }
                END { if (!found && inp && def == 1 && path != "") print path }
            ' "$base/profiles.ini" | tr -d '\r')"
            if [ -n "$candidate" ] && [ -d "$base/$candidate" ]; then
                printf '%s\n' "$base/$candidate"
                return 0
            fi
            while IFS= read -r path; do
                path="$(printf '%s' "$path" | tr -d '\r')"
                if [ -n "$path" ] && [ -d "$base/$path" ]; then
                    printf '%s\n' "$base/$path"
                    return 0
                fi
            done < <(awk -F= '/^Path=/{print $2}' "$base/profiles.ini")
        fi
    done
    return 1
}

gs_get() {
    local v
    v="$(gsettings get org.gnome.desktop.interface "$1" 2>/dev/null || true)"
    v="${v//\'/}"
    printf '%s' "$v"
}

check_setting() {
    local desc="$1" actual="$2" expected="$3"
    if [ "$actual" = "$expected" ]; then
        ok "$desc = $actual"
    else
        warn "$desc actual='${actual:-<vacío>}' (esperado '$expected')"
    fi
}

cmd_check() {
    ERRORS=0
    WARNINGS=0

    title "Paquetes (packages.txt)"
    local missing=()
    mapfile -t missing < <(missing_pkgs "$REPO/packages.txt")
    if [ "${#missing[@]}" -eq 0 ]; then
        ok "Todos los paquetes de packages.txt están instalados."
    else
        local p
        for p in "${missing[@]}"; do
            err "Paquete faltante: $p"
        done
    fi

    local missing_aur=()
    mapfile -t missing_aur < <(missing_pkgs "$REPO/packages-aur.txt")
    if [ "${#missing_aur[@]}" -gt 0 ]; then
        local p
        for p in "${missing_aur[@]}"; do
            warn "Paquete AUR faltante (instalar manualmente): $p"
        done
    else
        ok "Sin paquetes AUR pendientes."
    fi

    if command -v stow >/dev/null 2>&1; then
        ok "stow instalado: $(stow --version 2>/dev/null | head -n1 || true)"
    else
        err "stow no está instalado (sudo pacman -S stow)."
    fi

    title "Paquetes Stow (destinos en \$HOME)"
    local pkg rel target src linked fresh conflict n
    local conflicts=()
    for pkg in "${PKGS[@]}"; do
        linked=0; fresh=0; conflict=0; conflicts=()
        while IFS= read -r rel; do
            [ -n "$rel" ] || continue
            target="$HOME/$rel"
            src="$REPO/$pkg/$rel"
            if is_repo_link "$target" "$src"; then
                linked=$((linked + 1))
            elif [ -e "$target" ] || [ -L "$target" ]; then
                conflict=$((conflict + 1))
                conflicts+=("$rel")
            else
                fresh=$((fresh + 1))
            fi
        done < <(stow_files "$pkg")

        if [ "$conflict" -eq 0 ] && [ "$fresh" -eq 0 ]; then
            ok "$pkg: $linked archivo(s) ya enlazados al repo."
        elif [ "$conflict" -eq 0 ]; then
            warn "$pkg: $linked enlazado(s), $fresh por crear."
        else
            warn "$pkg: $linked enlazado(s), $fresh por crear, $conflict existente(s) como archivo normal (se reemplazarán, con backup)."
            n=0
            for rel in "${conflicts[@]}"; do
                [ "$n" -ge 8 ] && break
                printf '     - %s\n' "$rel"
                n=$((n + 1))
            done
            if [ "${#conflicts[@]}" -gt 8 ]; then
                printf '     … y %d más\n' "$((${#conflicts[@]} - 8))"
            fi
        fi
    done

    title "Fuentes, tema de íconos y cursor"
    if command -v fc-list >/dev/null 2>&1 && fc-list 2>/dev/null | grep "MesloLGS Nerd Font" >/dev/null; then
        ok "Fuente MesloLGS Nerd Font disponible."
    else
        err "Fuente MesloLGS Nerd Font no encontrada (ttf-meslo-nerd)."
    fi
    if [ -d /usr/share/icons/Papirus-Dark ]; then
        ok "Tema de íconos Papirus-Dark disponible."
    else
        err "Tema de íconos Papirus-Dark no encontrado (papirus-icon-theme)."
    fi
    if [ -d /usr/share/icons/Bibata-Modern-Classic ] || [ -d "$HOME/.icons/Bibata-Modern-Classic" ]; then
        ok "Cursor Bibata-Modern-Classic disponible."
    else
        err "Cursor Bibata-Modern-Classic no encontrado (bibata-cursor-theme)."
    fi

    title "Firefox"
    local ffprofile=""
    ffprofile="$(firefox_default_profile || true)"
    if [ -z "$ffprofile" ]; then
        err "No se encontró perfil por defecto de Firefox."
    else
        ok "Perfil por defecto: $ffprofile"
        target="$ffprofile/user.js"; src="$REPO/firefox/user.js"
        if is_repo_link "$target" "$src"; then
            ok "user.js apunta al repo."
        elif [ -e "$target" ] || [ -L "$target" ]; then
            warn "user.js existe como archivo normal (se enlazará al repo, con backup)."
        else
            warn "user.js no existe (se creará symlink al repo)."
        fi
        target="$ffprofile/chrome"; src="$REPO/firefox/chrome"
        if is_repo_link "$target" "$src"; then
            ok "chrome/ apunta al repo."
        elif [ -e "$target" ] || [ -L "$target" ]; then
            warn "chrome/ existe como directorio/archivo normal (se enlazará al repo, con backup)."
        else
            warn "chrome/ no existe (se creará symlink al repo)."
        fi
    fi

    title "Ajustes KDE / gsettings"
    check_setting "kdeglobals General/ColorScheme" \
        "$(kde_get "$HOME/.config/kdeglobals" General ColorScheme)" "MidnightViolet"
    check_setting "kdeglobals KDE/widgetStyle" \
        "$(kde_get "$HOME/.config/kdeglobals" KDE widgetStyle)" "Breeze"
    check_setting "kdeglobals Icons/Theme" \
        "$(kde_get "$HOME/.config/kdeglobals" Icons Theme)" "Papirus-Dark-Color"
    check_setting "dolphinrc UiSettings/ColorScheme" \
        "$(kde_get "$HOME/.config/dolphinrc" UiSettings ColorScheme)" "MidnightViolet"
    check_setting "kcminputrc Mouse/cursorTheme" \
        "$(kde_get "$HOME/.config/kcminputrc" Mouse cursorTheme)" "Bibata-Modern-Classic"

    if command -v gsettings >/dev/null 2>&1; then
        check_setting "gsettings icon-theme" "$(gs_get icon-theme)" "Papirus-Dark-Color"
        check_setting "gsettings cursor-theme" "$(gs_get cursor-theme)" "Bibata-Modern-Classic"
        check_setting "gsettings cursor-size" "$(gs_get cursor-size)" "24"
        check_setting "gsettings color-scheme" "$(gs_get color-scheme)" "prefer-dark"
    else
        warn "gsettings no está instalado; se omiten ajustes GTK."
    fi

    title "Wallpaper"
    if [ -f "$HOME/Imágenes/Wallpapers/wow-noche.jpg" ]; then
        ok "Wallpaper presente: ~/Imágenes/Wallpapers/wow-noche.jpg"
    else
        warn "Wallpaper faltante (~/Imágenes/Wallpapers/wow-noche.jpg); ./install.sh apply lo descarga."
    fi

    title "Resumen"
    printf 'Errores: %d · Avisos: %d\n' "$ERRORS" "$WARNINGS"
    if [ "$ERRORS" -gt 0 ]; then
        err "Hay $ERRORS error(es). Resolvelos antes o al aplicar."
        return 1
    fi
    ok "Sin errores."
    return 0
}

# Ejecuta un backup moviendo target -> dest (o lo muestra en dry-run).
backup_one() {
    local target="$1" dest="$2"
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "[dry-run] mkdir -p -- $(dirname "$dest")"
        echo "[dry-run] mv -- $target $dest"
    else
        mkdir -p -- "$(dirname "$dest")"
        mv -- "$target" "$dest"
        printf '  ↳ backup: %s → %s\n' "$target" "$dest"
    fi
}

cmd_apply() {
    local arg
    for arg in "$@"; do
        case "$arg" in
            --dry-run) DRY_RUN=1 ;;
            *) err "Opción desconocida para apply: $arg"; usage; return 2 ;;
        esac
    done

    title "1/8 Paquetes faltantes"
    local missing=()
    mapfile -t missing < <(missing_pkgs "$REPO/packages.txt")
    if [ "${#missing[@]}" -eq 0 ]; then
        ok "Todos los paquetes de packages.txt están instalados."
    else
        warn "Paquetes faltantes: ${missing[*]}"
        if [ "$DRY_RUN" -eq 1 ]; then
            echo "[dry-run] sudo pacman -S --needed ${missing[*]}"
        else
            local ans=""
            read -r -p "¿Instalar faltantes con sudo pacman -S --needed? [s/N] " ans || ans=""
            case "$ans" in
                s|S|si|sí|SI|SÍ) sudo pacman -S --needed "${missing[@]}" ;;
                *) warn "No se instalan; si falta stow el paso 3 fallará." ;;
            esac
        fi
    fi

    local missing_aur=()
    mapfile -t missing_aur < <(missing_pkgs "$REPO/packages-aur.txt")
    if [ "${#missing_aur[@]}" -gt 0 ]; then
        warn "Paquetes AUR faltantes (instalar a mano con helper AUR): ${missing_aur[*]}"
    fi

    if ! command -v stow >/dev/null 2>&1; then
        if [ "$DRY_RUN" -eq 1 ]; then
            warn "stow no está instalado; en una aplicación real se instalaría en el paso 1."
        else
            err "stow no está instalado; instalalo (sudo pacman -S stow) y reintentá."
            return 1
        fi
    fi

    title "2/8 Backup de archivos existentes"
    local pkg rel target src dest moved=0
    for pkg in "${PKGS[@]}"; do
        while IFS= read -r rel; do
            [ -n "$rel" ] || continue
            target="$HOME/$rel"
            src="$REPO/$pkg/$rel"
            if is_repo_link "$target" "$src"; then
                continue
            fi
            if [ -e "$target" ] || [ -L "$target" ]; then
                dest="$BACKUP_BASE/$TS/$rel"
                backup_one "$target" "$dest"
                moved=$((moved + 1))
            fi
        done < <(stow_files "$pkg")
    done
    if [ "$moved" -eq 0 ]; then
        ok "No hay archivos que respaldar."
    elif [ "$DRY_RUN" -eq 1 ]; then
        ok "Se respaldarían $moved archivo(s) en $BACKUP_BASE/$TS"
    else
        ok "$moved archivo(s) respaldado(s) en $BACKUP_BASE/$TS"
    fi

    title "3/8 Stow"
    if command -v stow >/dev/null 2>&1; then
        if [ "$DRY_RUN" -eq 1 ]; then
            echo "[dry-run] stow --no-folding -d \"$REPO\" -t \"$HOME\" --restow ${PKGS[*]}"
            stow -n -v --no-folding -d "$REPO" -t "$HOME" --restow "${PKGS[@]}" || \
                warn "stow -n reportó conflictos (normal en dry-run si hay archivos a respaldar)."
        else
            stow --no-folding -d "$REPO" -t "$HOME" --restow "${PKGS[@]}"
            ok "Paquetes enlazados: ${PKGS[*]}"
        fi
    else
        echo "[dry-run] stow --no-folding -d \"$REPO\" -t \"$HOME\" --restow ${PKGS[*]}"
    fi

    title "4/8 Firefox"
    local ffprofile=""
    ffprofile="$(firefox_default_profile || true)"
    if [ -z "$ffprofile" ]; then
        warn "No se encontró perfil por defecto de Firefox; se omite."
    else
        target="$ffprofile/user.js"; src="$REPO/firefox/user.js"
        if is_repo_link "$target" "$src"; then
            ok "user.js ya apunta al repo."
        else
            if [ -e "$target" ] || [ -L "$target" ]; then
                backup_one "$target" "$BACKUP_BASE/$TS/${target#"$HOME"/}"
            fi
            if [ "$DRY_RUN" -eq 1 ]; then
                echo "[dry-run] ln -sfn -- $src $target"
            else
                ln -sfn -- "$src" "$target"
                ok "user.js → repo/firefox/user.js"
            fi
        fi

        target="$ffprofile/chrome"; src="$REPO/firefox/chrome"
        if is_repo_link "$target" "$src"; then
            ok "chrome/ ya apunta al repo."
        else
            if [ -e "$target" ] || [ -L "$target" ]; then
                backup_one "$target" "$BACKUP_BASE/$TS/${target#"$HOME"/}"
            fi
            if [ "$DRY_RUN" -eq 1 ]; then
                echo "[dry-run] ln -sfn -- $src $target"
            else
                ln -sfn -- "$src" "$target"
                ok "chrome/ → repo/firefox/chrome"
            fi
        fi
    fi

    title "5/8 Ajustes KDE / GTK"
    if command -v kwriteconfig6 >/dev/null 2>&1; then
        if [ "$DRY_RUN" -eq 1 ]; then
            echo "[dry-run] kwriteconfig6 --file kdeglobals --group General --key ColorScheme MidnightViolet"
            echo "[dry-run] kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze"
            echo "[dry-run] kwriteconfig6 --file kdeglobals --group Icons --key Theme Papirus-Dark-Color"
            echo "[dry-run] kwriteconfig6 --file dolphinrc --group UiSettings --key ColorScheme MidnightViolet"
            echo "[dry-run] kwriteconfig6 --file kcminputrc --group Mouse --key cursorTheme Bibata-Modern-Classic"
        else
            kwriteconfig6 --file kdeglobals --group General --key ColorScheme MidnightViolet
            kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
            kwriteconfig6 --file kdeglobals --group Icons --key Theme Papirus-Dark-Color
            kwriteconfig6 --file dolphinrc --group UiSettings --key ColorScheme MidnightViolet
            kwriteconfig6 --file kcminputrc --group Mouse --key cursorTheme Bibata-Modern-Classic
            ok "kwriteconfig6 aplicado."
        fi
    else
        warn "kwriteconfig6 no encontrado; se omiten ajustes KDE."
    fi

    if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
        if [ "$DRY_RUN" -eq 1 ]; then
            echo "[dry-run] plasma-apply-colorscheme MidnightViolet"
        else
            plasma-apply-colorscheme MidnightViolet >/dev/null 2>&1 || \
                warn "plasma-apply-colorscheme falló (ignorado)."
        fi
    else
        warn "plasma-apply-colorscheme no encontrado; se omite."
    fi

    if command -v gsettings >/dev/null 2>&1; then
        if [ "$DRY_RUN" -eq 1 ]; then
            echo "[dry-run] gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark-Color'"
            echo "[dry-run] gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Classic'"
            echo "[dry-run] gsettings set org.gnome.desktop.interface cursor-size 24"
            echo "[dry-run] gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'"
        else
            gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark-Color' || warn "No se pudo fijar icon-theme."
            gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Classic' || warn "No se pudo fijar cursor-theme."
            gsettings set org.gnome.desktop.interface cursor-size 24 || warn "No se pudo fijar cursor-size."
            gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || warn "No se pudo fijar color-scheme."
            ok "gsettings aplicado."
        fi
    else
        warn "gsettings no encontrado; se omiten ajustes GTK."
    fi

    title "6/8 Carpeta de clips"
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "[dry-run] mkdir -p -- $HOME/Vídeos/Clips"
    else
        mkdir -p -- "$HOME/Vídeos/Clips"
        ok "Carpeta lista: ~/Vídeos/Clips"
    fi

    title "7/8 Wallpaper"
    local wallpaper="$HOME/Imágenes/Wallpapers/wow-noche.jpg"
    local wallpaper_url="https://w.wallhaven.cc/full/28/wallhaven-287eg9.jpg"
    if [ -f "$wallpaper" ]; then
        ok "Wallpaper presente: $wallpaper"
    elif [ "$DRY_RUN" -eq 1 ]; then
        echo "[dry-run] mkdir -p -- $(dirname "$wallpaper")"
        echo "[dry-run] curl -fL -A \"Mozilla/5.0\" -o $wallpaper $wallpaper_url"
    else
        mkdir -p -- "$(dirname "$wallpaper")"
        if curl -fL -A "Mozilla/5.0" -o "$wallpaper" "$wallpaper_url"; then
            ok "Wallpaper descargado: $wallpaper"
        else
            rm -f -- "$wallpaper"
            warn "No se pudo descargar el wallpaper; poné tu propio fondo y ajustá hypr/.config/hypr/hyprpaper.conf."
        fi
    fi

    title "8/8 Recargar sesión Hyprland"
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        if [ "$DRY_RUN" -eq 1 ]; then
            echo "[dry-run] hyprctl reload"
            echo "[dry-run] pkill -SIGUSR2 -x waybar"
        else
            if command -v hyprctl >/dev/null 2>&1; then
                hyprctl reload || warn "hyprctl reload falló."
            fi
            pkill -SIGUSR2 -x waybar || true
            ok "Hyprland recargado y waybar señalizado."
        fi
    else
        ok "No hay sesión Hyprland activa; no se recarga nada."
    fi

    if [ "$DRY_RUN" -eq 1 ]; then
        ok "Dry-run completado: no se modificó nada."
    else
        ok "Aplicación completada."
    fi
}

case "${1:-help}" in
    check)
        shift
        cmd_check "$@"
        ;;
    apply)
        shift
        cmd_apply "$@"
        ;;
    help|-h|--help)
        usage
        ;;
    *)
        err "Comando desconocido: $1"
        usage
        exit 2
        ;;
esac
