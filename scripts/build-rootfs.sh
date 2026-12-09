#!/bin/sh
# build-rootfs.sh — assemble the NovaOS root filesystem into build/rootfs.
# Combines: rootfs/ skeleton + BusyBox install + kernel modules.
# Flags: --no-kernel-check (allow building rootfs even if kernel not present, for sandbox)
set -e
cd "$(dirname "$0")/.."

NO_KERNEL_CHECK=0
if [ "$1" = "--no-kernel-check" ]; then NO_KERNEL_CHECK=1; shift; fi

BUILD=build
ROOTFS="$BUILD/rootfs"
BUSYBOX_SRC=$(ls -d $BUILD/busybox-*/ 2>/dev/null | head -1)

[ -n "$BUSYBOX_SRC" ] && [ -x "${BUSYBOX_SRC}busybox" ] || {
    echo "BusyBox not built yet — run 'make busybox' first."; exit 1; }

echo "==> Assembling rootfs in $ROOTFS ..."
rm -rf "$ROOTFS"
mkdir -p "$ROOTFS"

# 1. Copy the NovaOS skeleton (etc/, usr/, home/, root/, ...).
cp -a rootfs/. "$ROOTFS/"

# 2. Install BusyBox + applet symlinks into the rootfs.
make -C "$BUSYBOX_SRC" CONFIG_PREFIX="$(pwd)/$ROOTFS" install >/dev/null

# 3. Standard directory layout.
mkdir -p "$ROOTFS/proc" "$ROOTFS/sys" "$ROOTFS/dev" "$ROOTFS/run" "$ROOTFS/tmp" "$ROOTFS/mnt" "$ROOTFS/media" "$ROOTFS/opt" "$ROOTFS/srv" "$ROOTFS/boot"
mkdir -p "$ROOTFS/var/log" "$ROOTFS/var/run" "$ROOTFS/var/lib" "$ROOTFS/var/tmp" "$ROOTFS/var/cache" "$ROOTFS/var/spool"
mkdir -p "$ROOTFS/etc/init.d" "$ROOTFS/etc/default" "$ROOTFS/etc/skel"
# NOVA Desktop placeholder (created only if desktop overlay exists)
if [ -d "desktop/rootfs-overlay" ]; then
    echo "    desktop overlay: copying desktop/rootfs-overlay -> $ROOTFS"
    cp -a desktop/rootfs-overlay/. "$ROOTFS/" 2>/dev/null || true
fi

# 4. Kernel modules (installed by build-kernel.sh, if present).
if [ -d "$ROOTFS/lib/modules" ]; then
    echo "    kernel modules: $(ls "$ROOTFS/lib/modules" | tr '\n' ' ')"
else
    if [ "$NO_KERNEL_CHECK" = "0" ] && [ ! -f "out/bzImage" ]; then
        echo "    NOTE: no kernel modules (out/bzImage not built yet) — run 'make kernel' to include drivers"
    fi
fi

# 5. Permissions + ownership for sensitive files.
chmod 755 "$ROOTFS/sbin/init" 2>/dev/null || true   # busybox init symlink target
chmod 600 "$ROOTFS/etc/shadow" 2>/dev/null || true
chmod 755 "$ROOTFS"/etc/init.d/* "$ROOTFS"/usr/bin/nova-* \
          "$ROOTFS"/usr/share/udhcpc/default.script 2>/dev/null || true
# Harden: ensure no world-writable files in etc
chmod o-w "$ROOTFS/etc/passwd" "$ROOTFS/etc/group" 2>/dev/null || true

# 6. Version stamp.
VER=$(cat VERSION 2>/dev/null || echo "0.1.0")
echo "$VER" > "$ROOTFS/etc/novaos-version"
# Build metadata for debugging
echo "Built: $(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$ROOTFS/etc/novaos-build-info"
echo "Kernel: $(cat out/bzImage 2>/dev/null | strings | head -1 || echo 'not built')" >> "$ROOTFS/etc/novaos-build-info" 2>/dev/null || true

echo "Rootfs ready: $ROOTFS ($(du -sh "$ROOTFS" | cut -f1))"
echo "  Test it without QEMU:  make test"
