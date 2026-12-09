#!/bin/sh
# run-qemu-iso.sh — boot the NovaOS live ISO in QEMU (direct kernel boot).
# Usage: run-qemu-iso.sh [MEM_MB]   (default: 512)
set -e
cd "$(dirname "$0")/.."

MEM="${1:-512}"
ISO=out/novaos.iso
BZ=out/bzImage
INITRD=out/initramfs.cpio.gz

[ -f "$ISO" ] || { echo "ISO missing — run 'make iso' first."; exit 1; }
command -v qemu-system-x86_64 >/dev/null 2>&1 || {
    echo "qemu-system-x86_64 not found — see scripts/deps.sh"; exit 1; }

echo "Booting NovaOS live ISO in QEMU (${MEM}M RAM)..."
echo "  Login: root / root   (tty1 auto-logs in as root)"
echo "  Install to disk:  nova-install sda"
exec qemu-system-x86_64 \
    -m "$MEM" \
    -cdrom "$ISO" \
    -netdev user,id=net0 -device virtio-net-pci,netdev=net0 \
    -vga std \
    -boot order=d
