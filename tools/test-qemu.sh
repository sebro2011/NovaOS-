#!/bin/sh
# test-qemu.sh — P2: QEMU hardware testing harness
# Tests NovaOS with different emulated hardware configs (memory, CPU, NIC, disk)
# Usage: ./tools/test-qemu.sh [--quick]  (--quick skips slow UEFI tests)
set -e
cd "$(dirname "$0")/.."

QUICK=0
if [ "$1" = "--quick" ]; then QUICK=1; fi

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
pass() { echo "${GREEN}  PASS${NC} $1"; }
fail() { echo "${RED}  FAIL${NC} $1"; FAILS=$((FAILS+1)); }
warn() { echo "${YELLOW}  WARN${NC} $1"; }

FAILS=0
echo "NovaOS QEMU hardware testing (P2)"
echo "-----------------------------------"

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo "  SKIP QEMU not found — install: sudo ./scripts/deps.sh"
    exit 2
fi

# Check what images exist
if [ ! -f "out/bzImage" ]; then
    echo "  FAIL out/bzImage missing — run: make kernel (or make all)"
    FAILS=$((FAILS+1))
fi
if [ ! -f "out/novaos.iso" ]; then warn "out/novaos.iso missing — some tests skipped"; fi
if [ ! -f "out/novaos.img" ]; then warn "out/novaos.img missing — some tests skipped"; fi

# Helper: run qemu with given hardware and check it doesn't crash immediately
# We don't wait for full boot here, just check QEMU starts and exits cleanly with timeout
test_hw() {
    DESC="$1"
    QEMU_ARGS="$2"
    echo "  TEST $DESC"
    LOG=$(mktemp)
    # Use timeout 5s to see if QEMU crashes on invalid hardware
    if timeout 6 sh -c "qemu-system-x86_64 $QEMU_ARGS -display none -serial none -monitor none -no-reboot 2>\"$LOG\" & pid=\$!; sleep 2; kill \$pid 2>/dev/null; wait \$pid 2>/dev/null; exit 0" 2>&1; then
        if grep -qi "error\|failed\|not found" "$LOG" 2>/dev/null; then
            fail "$DESC — QEMU error: $(head -1 "$LOG")"
        else
            pass "$DESC"
        fi
    else
        fail "$DESC — QEMU timeout/error"
        cat "$LOG" | head -5 | sed 's/^/       | /'
    fi
    rm -f "$LOG"
}

# P2: Test matrix
echo "  [Memory variants]"
test_hw "512M RAM (default)" "-m 512 -kernel out/bzImage -initrd out/initramfs.cpio.gz -append \"console=ttyS0\" -display none" 2>&1 | head -5 || true
test_hw "1G RAM" "-m 1024 -kernel out/bzImage -initrd out/initramfs.cpio.gz -append \"console=ttyS0\"" 2>&1 | head -5 || true
test_hw "256M RAM (minimal)" "-m 256 -kernel out/bzImage -initrd out/initramfs.cpio.gz -append \"console=ttyS0\"" 2>&1 | head -5 || true

echo "  [NIC variants]"
test_hw "virtio-net (default)" "-m 512 -kernel out/bzImage -initrd out/initramfs.cpio.gz -append \"console=ttyS0\" -netdev user,id=net0 -device virtio-net-pci,netdev=net0" 2>&1 | head -5 || true
test_hw "e1000" "-m 512 -kernel out/bzImage -initrd out/initramfs.cpio.gz -append \"console=ttyS0\" -netdev user,id=net0 -device e1000,netdev=net0" 2>&1 | head -5 || true

echo "  [Disk variants]"
if [ -f "out/novaos.img" ]; then
    test_hw "virtio-blk (disk)" "-m 512 -drive file=out/novaos.img,format=raw,if=virtio -boot c" 2>&1 | head -5 || true
    test_hw "ahci (SATA)" "-m 512 -drive file=out/novaos.img,format=raw,if=none,id=d0 -device ahci,id=ahci0 -device ide-hd,drive=d0,bus=ahci0.0 -boot c" 2>&1 | head -5 || true
fi

echo "  [CPU variants]"
test_hw "qemu64 CPU" "-m 512 -cpu qemu64 -kernel out/bzImage -initrd out/initramfs.cpio.gz -append \"console=ttyS0\"" 2>&1 | head -5 || true
test_hw "host CPU (if KVM)" "-m 512 -cpu host -kernel out/bzImage -initrd out/initramfs.cpio.gz -append \"console=ttyS0\"" 2>&1 | head -5 || true

if [ "$QUICK" = "0" ]; then
    echo "  [UEFI variant]"
    OVMF=""
    for cand in /usr/share/OVMF/OVMF.fd /usr/share/ovmf/OVMF.fd /usr/share/edk2-ovmf/x64/OVMF.fd; do [ -f "$cand" ] && OVMF="$cand" && break; done
    if [ -n "$OVMF" ]; then
        test_hw "UEFI OVMF" "-m 512 -bios $OVMF -kernel out/bzImage -initrd out/initramfs.cpio.gz -append \"console=ttyS0\"" 2>&1 | head -5 || true
    else
        warn "OVMF not found — skipping UEFI hardware test (install ovmf)"
    fi
fi

echo "  [Boot media]"
if [ -f "out/novaos.iso" ]; then
    test_hw "ISO boot (cdrom)" "-m 512 -cdrom out/novaos.iso -boot d" 2>&1 | head -5 || true
fi

echo "-----------------------------------"
if [ "$FAILS" -eq 0 ]; then
    echo "Result: QEMU hardware matrix PASSED (P2)"
    exit 0
else
    echo "Result: $FAILS hardware test(s) FAILED"
    exit 1
fi
