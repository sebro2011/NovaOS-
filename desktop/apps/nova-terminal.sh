#!/bin/sh
# NOVA Terminal — wrapper to launch best available terminal
for term in lxterminal xterm st xfce4-terminal gnome-terminal; do
    if command -v "$term" >/dev/null 2>&1; then exec "$term" "$@"; fi
done
# Fallback: BusyBox shell in xterm if nothing else
exec xterm -e /bin/sh 2>/dev/null || exec /bin/sh
