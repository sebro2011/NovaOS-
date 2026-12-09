#!/bin/sh
# NOVA Settings — simple settings dialog (zenity or xterm fallback)
if command -v zenity >/dev/null 2>&1; then
    zenity --info --title="NOVA Settings" --text="NovaOS Settings\n\n1. Change wallpaper: feh --bg-scale <image>\n2. Change password: passwd\n3. Network: cat /etc/resolv.conf\n4. Sound: alsamixer" --width=400
else
    xterm -e "cat <<'EOF'
NOVA Settings
=============
1. Wallpaper: feh --bg-scale /usr/share/nova-desktop/wallpaper.png
2. Password:  passwd
3. Network:   cat /etc/resolv.conf
4. Sound:     alsamixer
Press Enter to exit
EOF
read dummy" &
fi
