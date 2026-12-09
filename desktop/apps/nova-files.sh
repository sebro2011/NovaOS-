#!/bin/sh
# NOVA Files — wrapper for file manager
for fm in pcmanfm thunar caja nautilus; do
    if command -v "$fm" >/dev/null 2>&1; then exec "$fm" "$@"; fi
done
exec xterm -e "ls -la ~; echo '--- NOVA Files fallback: install pcmanfm ---'; sh"
