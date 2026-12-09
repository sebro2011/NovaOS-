#!/bin/sh
# check-env.sh — verify host build dependencies before make all
# Exit 0 if ready, 1 if missing deps. Used by Makefile and CI.
set -e
MISSING=0
WARN=0

need() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "  MISSING  $1 — $2"
        MISSING=$((MISSING+1))
    else
        echo "  OK       $1"
    fi
}
opt() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "  OPTIONAL $1 — $2 (ISO may be BIOS-only)"
        WARN=$((WARN+1))
    else
        echo "  OK       $1"
    fi
}

echo "NovaOS build environment check"
echo "-----------------------------------"
echo "[Required]"
need gcc "C compiler (build-essential)"
need make "GNU Make"
need flex "kernel: flex lexer"
need bison "kernel: bison parser"
need bc "kernel: bc calculator"
need openssl "kernel: libssl-dev (check via pkg-config)"; pkg-config --exists openssl 2>/dev/null || { echo "    -> libssl-dev not found via pkg-config (try: sudo apt install libssl-dev)"; true; }
need cpio "initramfs packing (or busybox cpio fallback)"
need gzip "compression"
need xz "kernel XZ + squashfs"
need tar "archiving"
need curl "kernel download (or wget)"
echo "[ISO / Image]"
need xorriso "ISO creation (xorriso)"
need mksquashfs "live rootfs squashfs (squashfs-tools) — fallback to tar.gz if missing"
need sfdisk "disk image partitioning (fdisk)"
need mkfs.ext4 "ext4 formatting (e2fsprogs)"
need mkfs.vfat "EFI FAT image (dosfstools)"
need mformat "EFI FAT copy (mtools)"
need grub-mkimage "UEFI GRUB (grub-efi-amd64-bin)"; opt grub-mkimage "grub-mkimage for UEFI"
opt grub-mkrescue "grub-mkrescue for hybrid ISO"
opt isolinux.bin "BIOS isolinux (syslinux)"; if [ ! -f /usr/lib/syslinux/modules/bios/isolinux.bin ] && [ ! -f /usr/lib/syslinux/isolinux.bin ]; then echo "  OPTIONAL isolinux.bin — BIOS boot via isolinux (install syslinux)"; WARN=$((WARN+1)); else echo "  OK       isolinux.bin"; fi
echo "[QEMU / Test]"
opt qemu-system-x86_64 "QEMU BIOS test (qemu-system-x86)"
opt qemu-system-x86_64 "QEMU UEFI test needs OVMF.fd (ovmf)"
need chroot "rootfs test (coreutils)"

echo "-----------------------------------"
if [ "$MISSING" -gt 0 ]; then
    echo "Result: $MISSING required tool(s) missing — run: sudo ./scripts/deps.sh"
    echo "        $WARN optional missing (warnings only)"
    exit 1
else
    if [ "$WARN" -gt 0 ]; then
        echo "Result: READY with $WARN warning(s) — build will work with fallbacks"
    else
        echo "Result: READY — all dependencies present"
    fi
    exit 0
fi
