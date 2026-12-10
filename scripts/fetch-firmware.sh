#!/bin/sh
# fetch-firmware.sh — Kota 3: Fetch optional linux-firmware blobs into build/rootfs
# Default: minimal WiFi subset (~15MB) for bare-metal laptops.
# Full: --all fetches ~200MB (all WiFi + GPU).
# License: linux-firmware is mostly non-free — not bundled in ISO by default (see docs/FIRMWARE.md)
# Usage: ./scripts/fetch-firmware.sh [--all] [--list] [--clean]
set -e
cd "$(dirname "$0")/.."

MODE="minimal"
if [ "$1" = "--all" ]; then MODE="all"; fi
if [ "$1" = "--list" ]; then
    echo "Minimal subset (default):"
    echo "  iwlwifi-*.ucode (Intel AX200/AX201/AC9xxx) — 10M"
    echo "  ath10k/ ath9k_htc (Atheros) — 2M"
    echo "  rtw88/rtw89 (Realtek 8821/8852) — 2M"
    echo "  regulatory.db + regulatory.db.p7s"
    echo "Full (--all) adds: amdgpu, radeon, i915, nouveau, mediatek, brcm"
    exit 0
fi
if [ "$1" = "--clean" ]; then
    rm -rf build/linux-firmware build/firmware-staging
    echo "Cleaned firmware cache."
    exit 0
fi

SRC="build/linux-firmware"
if [ ! -d "$SRC/.git" ]; then
    echo "==> Kota 3: Cloning linux-firmware (depth 1, ~400M) ..."
    echo "    Press Ctrl-C to skip firmware (build will continue without WiFi blobs)"
    rm -rf "$SRC"
    git clone --depth 1 https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git "$SRC" 2>&1 | tail -5 || {
        echo "  WARN: git clone failed (offline?). Trying tarball..."
        mkdir -p "$SRC"
        # fallback: try kernel.org tarball if available
        if command -v curl >/dev/null 2>&1; then
            curl -L https://cdn.kernel.org/pub/linux/kernel/firmware/linux-firmware-20240215.tar.gz -o /tmp/fw.tar.gz 2>&1 | tail -3
            tar xzf /tmp/fw.tar.gz -C "$SRC" --strip-components=1 2>/dev/null || true
        fi
        [ -d "$SRC/ath10k" ] || { echo "  ERROR: cannot fetch firmware — run without --all for minimal build"; exit 1; }
    }
else
    echo "==> Firmware cache exists ($SRC) — updating ..."
    git -C "$SRC" pull --depth 1 2>&1 | tail -3 || true
fi

DEST="build/rootfs/lib/firmware"
if [ ! -d "build/rootfs" ]; then
    echo "  NOTE: build/rootfs not found — run 'make rootfs' first. Installing to staging build/firmware-staging"
    DEST="build/firmware-staging"
fi
mkdir -p "$DEST"

echo "==> Installing $MODE firmware -> $DEST"

install_fw() {
    # $1 = pattern relative to linux-firmware
    for f in $SRC/$1; do
        [ -e "$f" ] || continue
        rel=$(echo "$f" | sed "s|$SRC/||")
        mkdir -p "$DEST/$(dirname "$rel")"
        cp -a "$f" "$DEST/$rel" 2>/dev/null || true
    done
}

# Always: regulatory
install_fw "regulatory.db"
install_fw "regulatory.db.p7s"

# Minimal WiFi
install_fw "iwlwifi-*"
install_fw "ath10k/*"
install_fw "ath9k_htc/*"
install_fw "rtw88/*"
install_fw "rtw89/*"
install_fw "rtl_bt/*"
install_fw "rtlwifi/*"
install_fw "mediatek/*"

if [ "$MODE" = "all" ]; then
    echo "  Installing GPU + extra blobs (full) ..."
    install_fw "amdgpu/*"
    install_fw "radeon/*"
    install_fw "i915/*"
    install_fw "nouveau/*"
    install_fw "brcm/*"
    install_fw "intel/*"
    install_fw "nvidia/*"
    install_fw "qcom/*"
fi

SIZE=$(du -sh "$DEST" 2>/dev/null | cut -f1)
COUNT=$(find "$DEST" -type f | wc -l)
echo "Firmware installed: $COUNT files, $SIZE in $DEST"
echo "  List: ls $DEST"
echo "  Rebuild ISO to include: make iso"
echo "  License: see $SRC/LICENCE.* — non-free blobs, use at your own discretion"
