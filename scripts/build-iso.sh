#!/bin/sh
# build-iso.sh — create a bootable NovaOS live ISO (out/novaos.iso).
# Uses xorriso + GRUB (BIOS + UEFI). The ISO boots into a live NovaOS
# session (root auto-login on tty1); run `nova-install` to install.
# Requires: xorriso, grub-mkrescue / grub-mkimage, mtools (UEFI).
set -e
cd "$(dirname "$0")/.."

BUILD=build
OUT=out
ROOTFS="$BUILD/rootfs"
ISO="$OUT/novaos.iso"
STAGE="$BUILD/iso-stage"

[ -d "$ROOTFS" ] || { echo "Rootfs missing — run 'make rootfs' first."; exit 1; }
[ -f "$OUT/bzImage" ] || { echo "Kernel missing — run 'make kernel' first."; exit 1; }
[ -f "$OUT/initramfs.cpio.gz" ] || { echo "Initramfs missing — run 'make initramfs' first."; exit 1; }
command -v xorriso >/dev/null 2>&1 || { echo "xorriso not found — see scripts/deps.sh"; exit 1; }

mkdir -p "$OUT"
echo "==> Building live ISO ..."
rm -rf "$STAGE"
mkdir -p "$STAGE/boot/grub" "$STAGE/boot/syslinux"

cp "$OUT/bzImage" "$STAGE/boot/vmlinuz"
cp "$OUT/initramfs.cpio.gz" "$STAGE/boot/initramfs.cpio.gz"
cp boot/grub.cfg "$STAGE/boot/grub/grub.cfg"
cp boot/syslinux.cfg "$STAGE/boot/syslinux/syslinux.cfg"

# Live rootfs as squashfs (falls back to a plain tarball if mksquashfs
# is unavailable — the initramfs/init can unpack either).
if command -v mksquashfs >/dev/null 2>&1; then
    mksquashfs "$ROOTFS" "$STAGE/boot/rootfs.squashfs" -comp xz -b 1M >/dev/null
    echo "    rootfs.squashfs ($(du -h "$STAGE/boot/rootfs.squashfs" | cut -f1))"
else
    tar czf "$STAGE/boot/rootfs.tar.gz" -C "$ROOTFS" .
    echo "    rootfs.tar.gz (mksquashfs not found)"
fi

# BIOS boot files (isolinux) if available.
if [ -f /usr/lib/syslinux/isolinux.bin ] || [ -f /usr/lib/ISOLINUX/isolinux.bin ]; then
    ISO_DIR=$(dirname "$(find /usr/lib -name isolinux.bin 2>/dev/null | head -1)")
    cp "$ISO_DIR/isolinux.bin" "$STAGE/boot/syslinux/"
    cp "$ISO_DIR/ldlinux.c32" "$STAGE/boot/syslinux/" 2>/dev/null || true
    cp "$ISO_DIR/libutil.c32" "$STAGE/boot/syslinux/" 2>/dev/null || true
    cp "$ISO_DIR/libcom32.c32" "$STAGE/boot/syslinux/" 2>/dev/null || true
fi

xorriso -as mkisofs \
    -o "$ISO" \
    -V "NOVAOS_LIVE" \
    -J -r -l \
    -b boot/syslinux/isolinux.bin \
    -c boot/syslinux/boot.cat \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -eltorito-alt-boot -e boot/grub/efi.img -no-emul-boot \
    "$STAGE" >/dev/null 2>&1 || \
xorriso -as mkisofs -o "$ISO" -V "NOVAOS_LIVE" -J -r -l "$STAGE" >/dev/null

echo "ISO ready: $ISO ($(du -h "$ISO" | cut -f1))"
echo "Boot it with:  make run-iso"
