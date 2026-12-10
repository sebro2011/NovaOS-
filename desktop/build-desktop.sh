#!/bin/sh
# build-desktop.sh — P4 + Kota 4: Build NOVA Desktop overlay into build/rootfs
# Usage: ./desktop/build-desktop.sh [--check|--full]
# --check: verify host deps, --full: apt-get download + dpkg-deb -x (Debian host)
set -e
cd "$(dirname "$0")/.."

MODE="overlay"
if [ "$1" = "--check" ]; then
    echo "NOVA Desktop host check"
    echo "------------------------"
    for pkg in Xorg jwm tint2 pcmanfm xterm calamares lightdm; do
        if dpkg -l | grep -q "$pkg" 2>/dev/null || command -v "$pkg" >/dev/null 2>&1; then
            echo "  OK  $pkg"
        else
            echo "  MISSING $pkg (optional, install: sudo apt install xorg jwm)"
        fi
    done
    # Also check calamares config
    if [ -f "desktop/rootfs-overlay/etc/calamares/settings.conf" ]; then
        echo "  OK calamares config (Kota 4)"
    else
        echo "  MISSING calamares config"
    fi
    exit 0
elif [ "$1" = "--full" ]; then
    MODE="full"
fi

ROOTFS="build/rootfs"
[ -d "$ROOTFS" ] || { echo "Rootfs missing — run 'make rootfs' first"; exit 1; }
[ -d "desktop/rootfs-overlay" ] || { echo "desktop/rootfs-overlay not found"; exit 1; }

echo "==> Building NOVA Desktop $MODE -> $ROOTFS"
echo "    Host X packages check (optional, for full desktop):"
for bin in Xorg jwm; do
    if command -v "$bin" >/dev/null 2>&1; then echo "      OK $bin"; else echo "      WARN $bin not found — overlay will still add configs, but X won't run until installed"; fi
done

# Copy overlay (configs, scripts, wallpaper, calamares)
cp -a desktop/rootfs-overlay/. "$ROOTFS/"
echo "    Copied desktop/rootfs-overlay (configs + wallpaper + calamares)"

# Ensure perms
chmod +x "$ROOTFS/usr/bin/nova-desktop" 2>/dev/null || true
chmod +x "$ROOTFS/etc/init.d/S05desktop" 2>/dev/null || true
chmod +x "$ROOTFS/etc/init.d/S06lightdm" 2>/dev/null || true
chmod +x "$ROOTFS/usr/share/applications/calamares.desktop" 2>/dev/null || true
chmod 755 "$ROOTFS/home/nova" 2>/dev/null || true

# Create desktop flag so S05desktop knows to auto-start
mkdir -p "$ROOTFS/var/lib/nova"
touch "$ROOTFS/var/lib/nova/desktop-installed"
echo "0.1.2-kota4" > "$ROOTFS/usr/share/nova-desktop/version" 2>/dev/null || true

# Full bundle: download debs via apt and extract
if [ "$MODE" = "full" ]; then
    echo "    FULL mode: apt-get download + dpkg-deb -x (Debian/Ubuntu host only)"
    if ! command -v apt-get >/dev/null 2>&1; then
        echo "    WARN: apt-get not found — cannot fetch packages, overlay only"
    else
        mkdir -p build/desktop-debs
        echo "    Reading desktop/packages.txt ..."
        # Collect package list (ignore comments/empty)
        PKGS=$(grep -v "^#" desktop/packages.txt | grep -v "^$" | tr '\n' ' ')
        echo "    Packages: $PKGS"
        echo "    Downloading to build/desktop-debs/ (needs sudo apt-get update once)..."
        # Download each package and its deps would be ideal; simplified: download listed + let apt resolve deps via --print-uris
        # For now, just apt-get download listed packages (deps will be pulled if already cached, else warn)
        (cd build/desktop-debs && apt-get download $PKGS 2>&1 | tail -20 || echo "    WARN: some downloads failed — check apt sources")
        echo "    Extracting .debs into $ROOTFS ..."
        for deb in build/desktop-debs/*.deb; do
            [ -f "$deb" ] || continue
            echo "      Extracting $(basename $deb)"
            dpkg-deb --fsys-tarfile "$deb" 2>/dev/null | tar -x -C "$ROOTFS" 2>/dev/null || dpkg-deb -x "$deb" "$ROOTFS" 2>/dev/null || echo "        WARN: failed $deb"
        done
        # Fix perms for X
        chmod +x "$ROOTFS/usr/bin/"* 2>/dev/null || true
        SIZE=$(du -sh "$ROOTFS" | cut -f1)
        echo "    Full bundle size: $SIZE"
    fi
fi

# Desktop flag for calamares
if [ -f "$ROOTFS/etc/calamares/settings.conf" ]; then
    echo "    Calamares config present (Kota 4)"
    touch "$ROOTFS/var/lib/nova/calamares-installed"
fi

echo "Desktop overlay ready: $ROOTFS ($(du -sh "$ROOTFS" | cut -f1 || echo "?"))"
echo "  Rebuild ISO:  make iso && make verify-iso"
echo "  In QEMU/live: login as nova, run: nova-desktop  or  calamares (if --full)"
echo "  Check configs: ls $ROOTFS/usr/share/nova-desktop/ && cat $ROOTFS/home/nova/.xinitrc"
