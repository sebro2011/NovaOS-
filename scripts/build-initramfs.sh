#!/bin/sh
# build-initramfs.sh — build out/initramfs.cpio.gz from initramfs/ + BusyBox.
# The initramfs contains a minimal early-boot environment: BusyBox applets
# and initramfs/init, which finds the real root and switch_roots into it.
set -e
cd "$(dirname "$0")/.."

BUILD=build
OUT=out
STAGE="$BUILD/initramfs-stage"
BUSYBOX_SRC=$(ls -d $BUILD/busybox-*/ 2>/dev/null | head -1)

[ -n "$BUSYBOX_SRC" ] && [ -x "${BUSYBOX_SRC}busybox" ] || {
    echo "BusyBox not built yet — run 'make busybox' first."; exit 1; }

mkdir -p "$OUT"
echo "==> Building initramfs ..."
rm -rf "$STAGE"
mkdir -p "$STAGE" "$STAGE/dev"

# BusyBox (static) + applet symlinks.
cp "${BUSYBOX_SRC}busybox" "$STAGE/busybox"
chmod 755 "$STAGE/busybox"
# Create applet symlinks as relative links to ./busybox (don't use --install -s
# because it can create absolute symlinks and overwrites init).
BB="$(pwd)/$STAGE/busybox"
for app in $("$BB" --list); do
    # Don't clobber the busybox binary itself, and don't create an 'init'
    # symlink here — the real init script will be placed afterwards.
    case "$app" in
        busybox|init) continue ;;
        *) ln -sf busybox "$STAGE/$app" ;;
    esac
done

# Early-boot init script (must come AFTER applet links, and must not follow
# an existing 'init' symlink — so remove it first).
rm -f "$STAGE/init"
cp initramfs/init "$STAGE/init"
chmod 755 "$STAGE/init"

# Minimal device nodes (devtmpfs is mounted by init, but keep console/null).
mknod -m 600 "$STAGE/dev/console" c 5 1 2>/dev/null || true
mknod -m 666 "$STAGE/dev/null"    c 1 3 2>/dev/null || true
mknod -m 666 "$STAGE/dev/zero"    c 1 5 2>/dev/null || true

# Pack it. Prefer the host cpio; fall back to BusyBox cpio.
# Use 'find . -print0 | cpio --null' to handle all filenames safely.
if command -v cpio >/dev/null 2>&1; then
    ( cd "$STAGE" && find . -print0 | cpio --null -o -H newc 2>/dev/null | gzip -9 > "../../$OUT/initramfs.cpio.gz" )
else
    ( cd "$STAGE" && find . | "$BB" cpio -o -H newc 2>/dev/null | gzip -9 > "../../$OUT/initramfs.cpio.gz" )
fi

echo "Initramfs ready: $OUT/initramfs.cpio.gz ($(du -h $OUT/initramfs.cpio.gz | cut -f1))"
