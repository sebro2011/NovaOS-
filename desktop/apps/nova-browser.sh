#!/bin/sh
# NOVA Browser — wrapper for web browser
for br in dillo firefox chromium epiphany links2; do
    if command -v "$br" >/dev/null 2>&1; then
        case "$br" in
            links2) exec "$br" -g "http://localhost" "$@" ;;
            *) exec "$br" "$@" ;;
        esac
    fi
done
exec xterm -e "echo 'No GUI browser found. Try: nova-pkg install dillo'; sh"
