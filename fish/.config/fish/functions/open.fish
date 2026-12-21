# Abre rutas con la aplicación predeterminada sin bloquear la terminal.
# Los directorios se abren en Dolphin (ver ~/.config/mimeapps.list).
function open --description 'Abre archivos o carpetas con la app predeterminada'
    if test (count $argv) -eq 0
        echo "uso: open <ruta>..." >&2
        return 1
    end

    for ruta in $argv
        if not test -e "$ruta"
            echo "open: no existe '$ruta'" >&2
            return 1
        end
        setsid -f xdg-open "$ruta" >/dev/null 2>&1
    end
end
