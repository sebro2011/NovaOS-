#!/bin/sh
# run-qemu.sh — boot the NovaOS disk image in QEMU.
# Usage: run-qemu.sh [MEM_MB]   (default: 512)
set -e
cd "$(dirname "$0")/.."

MEM="${1:-512}"
IMG=out/novaos.img

[ -f "$IMG" ] || { echo "Image missing — run 'make image' first."; exit 1; }
command -v qemu-system-x86_64 >/dev/null 2>&1 || {
    echo "qemu-system-x86_64 not found — see scripts/deps.sh"; exit 1; }

echo "Booting NovaOS disk image in QEMU (${MEM}M RAM)..."
echo "  Login: root / root   (tty1 auto-logs in as root)"
echo "  Quit QEMU: Ctrl+A then X"
exec qemu-system-x86_64 \
    -m "$MEM" \
    -drive file="$IMG",format=raw,if=virtio \
    -netdev user,id=net0 -device virtio-net-pci,netdev=net0 \
    -vga std \
    -boot order=c
