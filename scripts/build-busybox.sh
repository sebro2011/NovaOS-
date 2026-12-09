#!/bin/sh
# build-busybox.sh — download, configure and build BusyBox (static).
# Usage: build-busybox.sh [BUSYBOX_VERSION] [JOBS]
#   BUSYBOX_VERSION  git tag from mirror/busybox (default: 1_36_1)
#   JOBS             parallel jobs (default: nproc)
#
# Output: build/busybox-<version>/busybox (static binary)
set -e
cd "$(dirname "$0")/.."

BUSYBOX_VERSION="${1:-1_36_1}"
JOBS="${2:-$(nproc)}"
BUILD=build
SRC="$BUILD/busybox-$BUSYBOX_VERSION"
URL="https://codeload.github.com/mirror/busybox/tar.gz/refs/tags/$BUSYBOX_VERSION"

mkdir -p "$BUILD"

if [ ! -d "$SRC" ]; then
    echo "==> Downloading BusyBox $BUSYBOX_VERSION ..."
    echo "    $URL"
    curl -fL "$URL" -o "$BUILD/busybox.tar.gz" || wget -O "$BUILD/busybox.tar.gz" "$URL"
    echo "==> Extracting ..."
    tar xzf "$BUILD/busybox.tar.gz" -C "$BUILD"
    rm -f "$BUILD/busybox.tar.gz"
fi

cd "$SRC"

echo "==> Configuring BusyBox ..."
if [ -f ../../busybox/novaos-busybox.config ]; then
    cp ../../busybox/novaos-busybox.config .config
    # Accept defaults for any symbols the shipped config does not mention.
    yes '' | make oldconfig >/dev/null 2>&1 || true
else
    make defconfig
    # Static linking: one binary, no shared-library surprises.
    sed -i 's/^# CONFIG_STATIC is not set/CONFIG_STATIC=y/' .config
    yes '' | make oldconfig >/dev/null 2>&1 || true
fi

echo "==> Building BusyBox ..."
make -j"$JOBS"
echo "BusyBox built: $SRC/busybox ($(du -h busybox | cut -f1), static: $(file busybox 2>/dev/null | grep -o static || echo check-manually))"
