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

# --- BIOS boot files (isolinux) if available ---------------------------------
HAS_ISOLINUX=0
if [ -f /usr/lib/syslinux/modules/bios/isolinux.bin ] || [ -f /usr/lib/syslinux/isolinux.bin ] || [ -f /usr/lib/ISOLINUX/isolinux.bin ]; then
    ISO_DIR=""
    for cand in /usr/lib/syslinux/modules/bios /usr/lib/syslinux /usr/lib/ISOLINUX /usr/share/syslinux; do
        if [ -f "$cand/isolinux.bin" ]; then ISO_DIR="$cand"; break; fi
    done
    if [ -n "$ISO_DIR" ]; then
        echo "    BIOS boot: using $ISO_DIR/isolinux.bin"
        cp "$ISO_DIR/isolinux.bin" "$STAGE/boot/syslinux/"
        cp "$ISO_DIR/ldlinux.c32" "$STAGE/boot/syslinux/" 2>/dev/null || true
        cp "$ISO_DIR/libutil.c32" "$STAGE/boot/syslinux/" 2>/dev/null || true
        cp "$ISO_DIR/libcom32.c32" "$STAGE/boot/syslinux/" 2>/dev/null || true
        HAS_ISOLINUX=1
    fi
else
    echo "    BIOS boot: isolinux.bin not found — will use GRUB-only BIOS boot"
fi

# --- UEFI boot image (GRUB EFI) ----------------------------------------------
# Explicitly create efi.img instead of assuming xorriso will find it.
# This fixes the “GRUB EFI boot image not created” reliability issue.
HAS_EFI=0
EFI_IMG="$STAGE/boot/grub/efi.img"
if command -v grub-mkimage >/dev/null 2>&1 && command -v mformat >/dev/null 2>&1; then
    echo "    UEFI boot: creating $EFI_IMG via grub-mkimage ..."
    # Create 4M FAT image for EFI System Partition
    dd if=/dev/zero of="$EFI_IMG" bs=1M count=4 status=none
    mkfs.vfat "$EFI_IMG" >/dev/null 2>&1 || mkfs.fat -F 12 "$EFI_IMG" >/dev/null 2>&1 || true
    # Create GRUB EFI binary
    mkdir -p "$BUILD/efi-tmp/EFI/BOOT"
    if grub-mkimage -o "$BUILD/efi-tmp/EFI/BOOT/BOOTX64.EFI" -O x86_64-efi -p /boot/grub part_msdos part_gpt fat ext2 iso9660 normal boot linux echo configfile search 2>/dev/null; then
        # Copy into FAT image using mtools
        mcopy -i "$EFI_IMG" -s "$BUILD/efi-tmp"/* :: 2>/dev/null || mcopy -i "$EFI_IMG" "$BUILD/efi-tmp/EFI/BOOT/BOOTX64.EFI" ::EFI/BOOT/ 2>/dev/null || true
        # Also add grub.cfg for UEFI
        mkdir -p "$BUILD/efi-tmp/boot/grub"
        cp boot/grub.cfg "$BUILD/efi-tmp/boot/grub/" 2>/dev/null || true
        mcopy -i "$EFI_IMG" -s "$BUILD/efi-tmp/boot" :: 2>/dev/null || true
        rm -rf "$BUILD/efi-tmp"
        if [ -f "$EFI_IMG" ]; then
            echo "    UEFI boot image created ($(du -h "$EFI_IMG" | cut -f1))"
            HAS_EFI=1
        fi
    else
        echo "    UEFI: grub-mkimage failed — skipping UEFI (install grub-efi-amd64-bin + mtools)"
        rm -rf "$BUILD/efi-tmp"
        rm -f "$EFI_IMG"
    fi
elif command -v grub-mkrescue >/dev/null 2>&1; then
    echo "    UEFI: grub-mkimage not found but grub-mkrescue present — will use fallback"
else
    echo "    UEFI: grub-mkimage/grub-mkrescue not found — skipping UEFI (install grub-efi + mtools for UEFI boot)"
    echo "          ISO will still be BIOS-bootable"
fi

# --- Build ISO with appropriate boot options ---------------------------------
echo "    Building ISO (BIOS isolinux=$HAS_ISOLINUX, UEFI=$HAS_EFI) ..."

# Prefer grub-mkrescue if available (handles UEFI more reliably)
if command -v grub-mkrescue >/dev/null 2>&1 && [ "$HAS_EFI" = "1" ]; then
    # Use grub-mkrescue for full BIOS+UEFI hybrid
    echo "    Using grub-mkrescue for BIOS+UEFI hybrid ISO"
    grub-mkrescue -o "$ISO" "$STAGE" --compress=xz --fonts="" --themes="" -V "NOVAOS_LIVE" 2>/dev/null && \
        echo "    ISO created via grub-mkrescue" || HAS_EFI=0
fi

if [ ! -f "$ISO" ] || [ "$HAS_EFI" = "0" ]; then
    if [ "$HAS_ISOLINUX" = "1" ] && [ "$HAS_EFI" = "1" ]; then
        echo "    Using xorriso BIOS+UEFI hybrid"
        xorriso -as mkisofs \
            -o "$ISO" \
            -V "NOVAOS_LIVE" \
            -J -r -l \
            -b boot/syslinux/isolinux.bin \
            -c boot/syslinux/boot.cat \
            -no-emul-boot -boot-load-size 4 -boot-info-table \
            -eltorito-alt-boot -e boot/grub/efi.img -no-emul-boot \
            "$STAGE" >/dev/null 2>&1
    elif [ "$HAS_ISOLINUX" = "1" ]; then
        echo "    Using xorriso BIOS-only (isolinux)"
        xorriso -as mkisofs \
            -o "$ISO" \
            -V "NOVAOS_LIVE" \
            -J -r -l \
            -b boot/syslinux/isolinux.bin \
            -c boot/syslinux/boot.cat \
            -no-emul-boot -boot-load-size 4 -boot-info-table \
            "$STAGE" >/dev/null 2>&1
    elif [ "$HAS_EFI" = "1" ]; then
        echo "    Using xorriso UEFI-only"
        xorriso -as mkisofs \
            -o "$ISO" \
            -V "NOVAOS_LIVE" \
            -J -r -l \
            -eltorito-alt-boot -e boot/grub/efi.img -no-emul-boot \
            "$STAGE" >/dev/null 2>&1
    else
        echo "    WARNING: No BIOS/UEFI boot files — creating data-only ISO (for testing)"
        echo "             Install syslinux + grub-efi for bootable ISO: sudo ./scripts/deps.sh"
        xorriso -as mkisofs -o "$ISO" -V "NOVAOS_LIVE" -J -r -l "$STAGE" >/dev/null
    fi
fi

echo "ISO ready: $ISO ($(du -h "$ISO" | cut -f1))"
echo "Boot it with:  make run-iso"
# Note: use `make verify-iso` to check bootability without QEMU
