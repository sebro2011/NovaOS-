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
SRC="$BUILD/linux-$KERNEL_VERSION"
URL="https://codeload.github.com/torvalds/linux/tar.gz/refs/tags/$KERNEL_VERSION"

mkdir -p "$BUILD" "$OUT"

if [ ! -d "$SRC" ]; then
    echo "==> Downloading Linux kernel $KERNEL_VERSION ..."
    echo "    $URL"
    curl -fL "$URL" -o "$BUILD/kernel.tar.gz" || wget -O "$BUILD/kernel.tar.gz" "$URL"
    echo "==> Extracting ..."
    tar xzf "$BUILD/kernel.tar.gz" -C "$BUILD"
    rm -f "$BUILD/kernel.tar.gz"
fi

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
