#!/bin/bash
# VNC de respaldo: escucha SOLO en localhost; se accede por túnel SSH.
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/1000}"
if [ -z "${WAYLAND_DISPLAY:-}" ]; then
  for s in /run/user/1000/wayland-[0-9]*; do
    if [ -S "$s" ]; then WAYLAND_DISPLAY="$(basename "$s")"; break; fi
  done
fi
export WAYLAND_DISPLAY
exec /usr/bin/wayvnc -a -r 127.0.0.1 5900
