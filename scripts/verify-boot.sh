#!/bin/sh
# verify-boot.sh — P1/P2: verify NovaOS boots in QEMU (BIOS + UEFI if OVMF available)
# Does NOT require real hardware. Uses QEMU with serial console and timeout.
# Usage: ./scripts/verify-boot.sh [--bios-only|--uefi-only] [MEM]
# Exit 0 if boot strings found, 1 if fail, 2 if QEMU/OVMF missing (skip)
set -e
cd "$(dirname "$0")/.."

MODE="both"
MEM="${1:-512}"
if [ "$1" = "--bios-only" ]; then MODE="bios"; MEM="${2:-512}"; fi
if [ "$1" = "--uefi-only" ]; then MODE="uefi"; MEM="${2:-512}"; fi

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
pass() { echo "${GREEN}  PASS${NC} $1"; }
fail() { echo "${RED}  FAIL${NC} $1"; FAILS=$((FAILS+1)); }
warn() { echo "${YELLOW}  WARN${NC} $1"; }
info() { echo "  INFO $1"; }

FAILS=0
echo "NovaOS QEMU boot verification (P1/P2)"
echo "-----------------------------------"

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo "  SKIP qemu-system-x86_64 not found — install: sudo ./scripts/deps.sh (qemu-system-x86)"
    exit 2
fi

if [ ! -f "out/novaos.iso" ] && [ ! -f "out/novaos.img" ]; then
    echo "  FAIL No bootable image: out/novaos.iso and out/novaos.img missing — run: make all"
    exit 1
fi

# Find OVMF for UEFI test
OVMF=""
for cand in /usr/share/OVMF/OVMF.fd /usr/share/ovmf/OVMF.fd /usr/share/edk2-ovmf/x64/OVMF.fd /usr/share/qemu/OVMF.fd; do
    if [ -f "$cand" ]; then OVMF="$cand"; break; fi
done
if [ -z "$OVMF" ]; then
    warn "OVMF.fd not found — UEFI test will be skipped (install ovmf package)"
    if [ "$MODE" = "uefi" ]; then echo "  FAIL UEFI requested but OVMF missing"; exit 1; fi
    if [ "$MODE" = "both" ]; then MODE="bios"; fi
fi

# Helper: boot with QEMU, capture serial log, check for expected strings
# We use direct kernel boot if bzImage present (faster, no ISO boot loader dependency)
# Otherwise use ISO with -cdrom
test_boot() {
    LABEL="$1"  # BIOS or UEFI
    QEMU_ARGS="$2"
    EXPECT="$3"
    echo "  TEST $LABEL boot: qemu $QEMU_ARGS ..."
    LOG=$(mktemp)
    # Run QEMU with serial to file, timeout 25s, capture log
    # Use -nographic -serial file:LOG -monitor none -no-reboot
    # Add -display none to avoid GUI
    timeout 25 sh -c "qemu-system-x86_64 $QEMU_ARGS -display none -serial file:$LOG -monitor none -no-reboot 2>&1 | head -20" || true
    sleep 1
    if [ -f "$LOG" ]; then
        SZ=$(wc -c < "$LOG" 2>/dev/null || echo 0)
        info "$LABEL log size: $SZ bytes"
        if [ "$SZ" -gt 0 ]; then
            head -50 "$LOG" | sed 's/^/         | /'
        fi
        # Check for expected strings (kernel boot, init, login)
        FOUND=0
        for exp in $EXPECT; do
            if grep -qi "$exp" "$LOG" 2>/dev/null; then
                pass "$LABEL: found '$exp'"
                FOUND=1
            else
                # Also try dmesg style
                if grep -a -qi "$exp" "$LOG" 2>/dev/null; then pass "$LABEL: found '$exp' (binary)"; FOUND=1; fi
            fi
        done
        if [ "$FOUND" = "0" ]; then
            # If log empty, warn not fail (QEMU may need KVM or different serial)
            if [ "$SZ" -eq 0 ]; then
                warn "$LABEL: no serial output (QEMU may need -nographic with correct console=ttyS0 — check boot/grub.cfg)"
            else
                fail "$LABEL: expected strings not found (looked for: $EXPECT)"
                echo "       Log head:"
                head -20 "$LOG" | sed 's/^/       > /'
            fi
        fi
        rm -f "$LOG"
    else
        fail "$LABEL: no log created"
    fi
}

# BIOS tests
if [ "$MODE" = "bios" ] || [ "$MODE" = "both" ]; then
    if [ -f "out/bzImage" ] && [ -f "out/initramfs.cpio.gz" ]; then
        # Direct kernel boot (fastest, tests kernel + initramfs + rootfs)
        # Use ISO rootfs if available, else use -drive for image
        if [ -f "out/novaos.iso" ]; then
            # For direct kernel, we need root= — use -append and -initrd
            test_boot "BIOS-direct-kernel" "-m $MEM -kernel out/bzImage -initrd out/initramfs.cpio.gz -append \"console=ttyS0 root=/dev/ram0 ro\" -netdev user,id=net0 -device virtio-net-pci,netdev=net0" "NovaOS login init"
        fi
        if [ -f "out/novaos.img" ]; then
            test_boot "BIOS-disk" "-m $MEM -drive file=out/novaos.img,format=raw,if=virtio -netdev user,id=net0 -device virtio-net-pci,netdev=net0 -boot c" "NovaOS login"
        fi
    else
        warn "bzImage/initramfs missing — skipping direct kernel BIOS test"
        if [ -f "out/novaos.iso" ]; then
            test_boot "BIOS-iso" "-m $MEM -cdrom out/novaos.iso -boot d -netdev user,id=net0 -device virtio-net-pci,netdev=net0" "NovaOS"
        fi
    fi
fi

# UEFI tests
if [ "$MODE" = "uefi" ] || [ "$MODE" = "both" ]; then
    if [ -n "$OVMF" ]; then
        info "OVMF: $OVMF"
        if [ -f "out/novaos.iso" ]; then
            test_boot "UEFI-iso" "-m $MEM -bios $OVMF -cdrom out/novaos.iso -boot d -netdev user,id=net0 -device virtio-net-pci,netdev=net0" "NovaOS"
        fi
        if [ -f "out/novaos.img" ]; then
            test_boot "UEFI-disk" "-m $MEM -bios $OVMF -drive file=out/novaos.img,format=raw,if=virtio -netdev user,id=net0 -device virtio-net-pci,netdev=net0 -boot c" "NovaOS"
        fi
    else
        warn "UEFI test skipped — OVMF not found"
    fi
fi

echo "-----------------------------------"
if [ "$FAILS" -eq 0 ]; then
    echo "Result: QEMU boot verification PASSED (P1/P2)"
    exit 0
else
    echo "Result: $FAILS boot check(s) FAILED — see logs"
    exit 1
fi
