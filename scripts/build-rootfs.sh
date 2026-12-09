#!/bin/sh
# build-rootfs.sh — assemble the NovaOS root filesystem into build/rootfs.
# Combines: rootfs/ skeleton + BusyBox install + kernel modules.
set -e
cd "$(dirname "$0")/.."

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

# 4. Kernel modules (installed by build-kernel.sh, if present).
if [ -d "$ROOTFS/lib/modules" ]; then
    echo "    kernel modules: $(ls "$ROOTFS/lib/modules" | tr '\n' ' ')"
fi

# 5. Permissions + ownership for sensitive files.
chmod 755 "$ROOTFS/sbin/init" 2>/dev/null || true   # busybox init symlink target
chmod 600 "$ROOTFS/etc/shadow" 2>/dev/null || true
chmod 755 "$ROOTFS"/etc/init.d/* "$ROOTFS"/usr/bin/nova-* \
          "$ROOTFS"/usr/share/udhcpc/default.script 2>/dev/null || true

# 6. Version stamp.
VER=$(cat VERSION 2>/dev/null || echo "0.1.0")
echo "$VER" > "$ROOTFS/etc/novaos-version"

echo "Rootfs ready: $ROOTFS ($(du -sh "$ROOTFS" | cut -f1))"
echo "  Test it without QEMU:  make test"
