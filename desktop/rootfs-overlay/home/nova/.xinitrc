#!/bin/sh
# NOVA Desktop — .xinitrc
# Started by `nova-desktop` via xinit → JWM
export LANG=C.UTF-8
export GTK_THEME=Nova-Dark
export QT_QPA_PLATFORM=xcb

# Background
if command -v feh >/dev/null 2>&1; then
    feh --bg-scale /usr/share/nova-desktop/wallpaper.png &
elif command -v xsetroot >/dev/null 2>&1; then
    xsetroot -solid "#0b1020" &
fi

# Compositor (if picom present)
picom --daemon 2>/dev/null &

# Panel: tint2 preferred, fallback to JWM tray
if command -v tint2 >/dev/null 2>&1; then
    tint2 -c /etc/nova-desktop/tint2rc &
fi

# Desktop icons (pcmanfm desktop)
if command -v pcmanfm >/dev/null 2>&1; then
    pcmanfm --desktop --profile nova 2>/dev/null &
fi

# Exec window manager (JWM primary, fluxbox/openbox fallback)
if command -v jwm >/dev/null 2>&1; then
    exec jwm
elif command -v fluxbox >/dev/null 2>&1; then
    exec fluxbox
elif command -v openbox >/dev/null 2>&1; then
    exec openbox
else
    echo "NOVA Desktop: no window manager found (install jwm: sudo apt install jwm)"
    echo "Falling back to xterm"
    exec xterm
fi
