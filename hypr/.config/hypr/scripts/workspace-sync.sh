#!/usr/bin/env bash

NUMBER="$1"
ACTION="${2:-switch}"

if [[ ! "$NUMBER" =~ ^[1-5]$ ]]; then
    exit 1
fi

CURRENT=$(hyprctl -j monitors | jq -r '.[] | select(.focused) | .name')

LG_WS="$NUMBER"
SAMSUNG_WS="$((NUMBER + 10))"

if [[ "$CURRENT" == "HDMI-A-1" ]]; then
    TARGET="$SAMSUNG_WS"
else
    TARGET="$LG_WS"
fi

if [[ "$ACTION" == "move" ]]; then
    hyprctl dispatch "hl.dsp.window.move({ workspace = $TARGET })"
else
    # Cambiar el workspace del LG
    hyprctl dispatch 'hl.dsp.focus({ monitor = "DP-2" })'
    hyprctl dispatch "hl.dsp.focus({ workspace = $LG_WS })"

    # Cambiar el workspace del Samsung
    hyprctl dispatch 'hl.dsp.focus({ monitor = "HDMI-A-1" })'
    hyprctl dispatch "hl.dsp.focus({ workspace = $SAMSUNG_WS })"

    # Restaurar el foco al monitor original
    hyprctl dispatch "hl.dsp.focus({ monitor = \"$CURRENT\" })"
fi
