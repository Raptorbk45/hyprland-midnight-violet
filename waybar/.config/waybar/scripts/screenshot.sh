#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
exec 9>"${XDG_RUNTIME_DIR:?}/waybar-screenshot.lock"
flock -n 9 || exit 0
mode="${1:-region}"
case "$mode" in
    region)
        geometry=$(slurp -b '11192399' -c '79b8ff' -w 2) || exit 0
        [[ -n "$geometry" ]] || exit 0
        args=(-g "$geometry")
        ;;
    full) args=() ;;
    *) exit 2 ;;
esac
pictures=$(xdg-user-dir PICTURES 2>/dev/null) || pictures="$HOME/Pictures"
[[ -n "$pictures" ]] || pictures="$HOME/Pictures"
directory="$pictures/Capturas"
mkdir -p "$directory"
file=$(mktemp "$directory/Captura-$(date +%Y%m%d-%H%M%S)-XXXXXX.png")
if ! grim "${args[@]}" "$file"; then
    flock -u 9
    exec 9>&-
    rm -f "$file"
    notify-send -a Capturas 'No se pudo capturar la pantalla' || true
    exit 1
fi
# Release the single-flight lock before starting wl-copy. Wayland clipboard
# owners can stay alive after this script exits and would otherwise inherit fd 9.
flock -u 9
exec 9>&-
if wl-copy --type image/png < "$file"; then
    notify-send -a Capturas 'Captura guardada y copiada' "$file" || true
else
    notify-send -a Capturas 'Captura guardada' 'No se pudo copiar al portapapeles.' || true
fi
