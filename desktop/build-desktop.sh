#!/bin/sh
# build-desktop.sh — P4: Build NOVA Desktop overlay into build/rootfs
# Usage: ./desktop/build-desktop.sh [--check]
# --check just verifies host X deps without modifying rootfs
set -e
cd "$(dirname "$0")/.."

if [ "$1" = "--check" ]; then
    echo "NOVA Desktop host check"
    echo "------------------------"
    for pkg in Xorg jwm tint2 pcmanfm xterm; do
        if dpkg -l | grep -q "$pkg" 2>/dev/null || command -v "$pkg" >/dev/null 2>&1; then
            echo "  OK  $pkg"
        else
            echo "  MISSING $pkg (optional, install: sudo apt install xorg jwm)"
        fi
    done
    exit 0
fi

ROOTFS="build/rootfs"
[ -d "$ROOTFS" ] || { echo "Rootfs missing — run 'make rootfs' first"; exit 1; }
[ -d "desktop/rootfs-overlay" ] || { echo "desktop/rootfs-overlay not found"; exit 1; }

echo "==> Building NOVA Desktop overlay -> $ROOTFS"
echo "    Host X packages check (optional, for full desktop):"
for bin in Xorg jwm; do
    if command -v "$bin" >/dev/null 2>&1; then echo "      OK $bin"; else echo "      WARN $bin not found — overlay will still add configs, but X won't run until installed"; fi
done

# Copy overlay (configs, scripts, wallpaper)
cp -a desktop/rootfs-overlay/. "$ROOTFS/"
echo "    Copied desktop/rootfs-overlay (configs + wallpaper)"

# Ensure perms
chmod +x "$ROOTFS/usr/bin/nova-desktop" 2>/dev/null || true
chmod +x "$ROOTFS/etc/init.d/S05desktop" 2>/dev/null || true
chmod 755 "$ROOTFS/home/nova" 2>/dev/null || true

# Create desktop flag so S05desktop knows to auto-start
mkdir -p "$ROOTFS/var/lib/nova"
touch "$ROOTFS/var/lib/nova/desktop-installed"
echo "0.1.0-alpha" > "$ROOTFS/usr/share/nova-desktop/version" 2>/dev/null || true

# If host has Xorg binaries and we want to copy them (optional full bundle)
# This is heavy; we only do it if DESKTOP_BUNDLE=1 env is set
if [ "$DESKTOP_BUNDLE" = "1" ]; then
    echo "    DESKTOP_BUNDLE=1 — copying host X binaries (experimental, ~200M)..."
    # Example: copy Xorg and deps via debootstrap/chroot would go here
    # For now, just warn
    echo "    NOTE: Full bundle not yet implemented — add X via chroot or package manager"
fi

echo "Desktop overlay ready: $ROOTFS ($(du -sh "$ROOTFS" | cut -f1))"
echo "  Rebuild ISO:  make iso && make verify-iso"
echo "  In QEMU/live: login as nova, run: nova-desktop"
echo "  Check configs: ls $ROOTFS/usr/share/nova-desktop/ && cat $ROOTFS/home/nova/.xinitrc"
