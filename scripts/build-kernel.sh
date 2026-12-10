#!/bin/sh
# build-kernel.sh — download, configure and build the Linux kernel.
# Usage: build-kernel.sh [KERNEL_VERSION] [JOBS]
#   KERNEL_VERSION  git tag from torvalds/linux (default: v6.9)
#   JOBS            parallel jobs (default: nproc)
#
# Output: out/bzImage (+ modules staged for build-rootfs.sh)
set -e
cd "$(dirname "$0")/.."

KERNEL_VERSION="${1:-v6.9}"
JOBS="${2:-$(nproc)}"
BUILD=build
OUT=out
VER_NOV="${KERNEL_VERSION#v}"
SRC_CAND1="$BUILD/linux-$KERNEL_VERSION"
SRC_CAND2="$BUILD/linux-$VER_NOV"
SRC="$SRC_CAND1"
URL="https://codeload.github.com/torvalds/linux/tar.gz/refs/tags/$KERNEL_VERSION"

mkdir -p "$BUILD" "$OUT"

if [ -d "$SRC_CAND1" ]; then
    SRC="$SRC_CAND1"
elif [ -d "$SRC_CAND2" ]; then
    SRC="$SRC_CAND2"
else
    echo "==> Downloading Linux kernel $KERNEL_VERSION ..."
    echo "    $URL"
    curl -fL "$URL" -o "$BUILD/kernel.tar.gz" || wget -O "$BUILD/kernel.tar.gz" "$URL"
    echo "==> Extracting ..."
    tar xzf "$BUILD/kernel.tar.gz" -C "$BUILD"
    rm -f "$BUILD/kernel.tar.gz"
    if [ -d "$SRC_CAND1" ]; then
        SRC="$SRC_CAND1"
    elif [ -d "$SRC_CAND2" ]; then
        SRC="$SRC_CAND2"
    else
        SRC=$(ls -d "$BUILD"/linux-* 2>/dev/null | head -1)
        [ -n "$SRC" ] || { echo "ERROR: kernel extract failed — no linux-* dir in $BUILD"; ls -la "$BUILD" >&2; exit 1; }
        echo "    Detected extracted dir: $SRC"
    fi
fi

echo "==> Using kernel source: $SRC"
cd "$SRC"

echo "==> Configuring kernel (tinyconfig + NovaOS fragment) ..."
make tinyconfig
# Apply every CONFIG_* line from kernel/novaos.config
grep -E '^CONFIG_' ../../kernel/novaos.config | while IFS='=' read -r k v; do
    case "$v" in
        y) ./scripts/config --enable "$k" ;;
        m) ./scripts/config --module "$k" ;;
        n) ./scripts/config --disable "$k" ;;
        *) ./scripts/config --set-val "$k" "$v" ;;
    esac
done
make olddefconfig

echo "==> Building kernel (this takes a while) ..."
make -j"$JOBS" bzImage modules

echo "==> Installing kernel image + modules ..."
cp arch/x86/boot/bzImage ../../out/bzImage
# Stage modules where build-rootfs.sh expects them.
mkdir -p ../../build/rootfs/lib/modules
make modules_install INSTALL_MOD_PATH=../../build/rootfs
echo "Kernel built: out/bzImage ($(du -h ../../out/bzImage | cut -f1))"
