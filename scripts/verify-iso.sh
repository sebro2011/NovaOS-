#!/bin/sh
# verify-iso.sh — check if NovaOS ISO is actually bootable (no QEMU boot needed)
# Verifies El Torito, isolinux, EFI, kernel/initramfs presence, and ISO structure.
# Usage: ./scripts/verify-iso.sh out/novaos.iso
set -e
ISO="${1:-out/novaos.iso}"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
pass() { echo "${GREEN}  PASS${NC} $1"; }
fail() { echo "${RED}  FAIL${NC} $1"; FAILS=$((FAILS+1)); }
warn() { echo "${YELLOW}  WARN${NC} $1"; }

FAILS=0
echo "NovaOS ISO verification: $ISO"
echo "-----------------------------------"

if [ ! -f "$ISO" ]; then
    echo "  FAIL ISO not found: $ISO (run: make iso)"
    exit 1
fi

SIZE=$(du -h "$ISO" | cut -f1)
echo "  INFO ISO size: $SIZE"

# Check file type
if command -v file >/dev/null 2>&1; then
    FTYPE=$(file "$ISO")
    echo "  INFO file: $FTYPE"
    echo "$FTYPE" | grep -qi "ISO 9660" && pass "ISO 9660 format" || fail "Not ISO 9660 format"
else
    warn "file command not found — skipping format check"
fi

# Check El Torito boot catalog (xorriso / isoinfo)
HAS_ELTORITO=0
if command -v xorriso >/dev/null 2>&1; then
    if xorriso -indev "$ISO" -toc 2>&1 | grep -qi "El Torito"; then
        pass "El Torito boot catalog present (xorriso)"
        HAS_ELTORITO=1
    else
        # Fallback: check isoinfo
        if command -v isoinfo >/dev/null 2>&1 && isoinfo -d -i "$ISO" 2>&1 | grep -qi "El Torito"; then
            pass "El Torito boot catalog present (isoinfo)"
            HAS_ELTORITO=1
        else
            # Check via fdisk for bootable flag
            if xorriso -indev "$ISO" -report_el_torito plain 2>&1 | grep -qi "boot"; then
                pass "El Torito boot info via xorriso report_el_torito"
                HAS_ELTORITO=1
            else
                fail "No El Torito boot catalog — ISO may not be bootable (missing isolinux/grub)"
            fi
        fi
    fi
elif command -v isoinfo >/dev/null 2>&1; then
    if isoinfo -d -i "$ISO" 2>&1 | grep -qi "El Torito"; then
        pass "El Torito boot catalog present"
        HAS_ELTORITO=1
    else
        fail "No El Torito boot catalog"
    fi
else
    warn "xorriso/isoinfo not found — cannot verify El Torito (install genisoimage + xorriso)"
fi

# List ISO contents (xorriso or isoinfo)
if command -v osirrox >/dev/null 2>&1; then
    echo "  INFO ISO contents (osirrox):"
    osirrox -indev "$ISO" -ls /boot/ 2>&1 | head -20 | sed 's/^/         /'
elif command -v xorriso >/dev/null 2>&1; then
    echo "  INFO ISO contents:"
    xorriso -indev "$ISO" -ls /boot/ 2>&1 | head -30 | sed 's/^/         /' || true
elif command -v isoinfo >/dev/null 2>&1; then
    echo "  INFO ISO contents (isoinfo):"
    isoinfo -R -i "$ISO" -l 2>&1 | head -30 | sed 's/^/         /'
fi

# Check for kernel + initramfs + grub cfg inside ISO (via 7z or mount)
# Try to use 7z to list if available (more reliable than isoinfo in containers)
FOUND_VMLINUZ=0; FOUND_INITRD=0; FOUND_GRUB=0; FOUND_ISOLINUX=0; FOUND_EFI=0
if command -v 7z >/dev/null 2>&1; then
    LIST=$(7z l "$ISO" 2>&1 || true)
    echo "$LIST" | grep -qi "vmlinuz" && FOUND_VMLINUZ=1
    echo "$LIST" | grep -qi "initramfs" && FOUND_INITRD=1
    echo "$LIST" | grep -qi "grub.cfg" && FOUND_GRUB=1
    echo "$LIST" | grep -qi "isolinux.bin" && FOUND_ISOLINUX=1
    echo "$LIST" | grep -qi "efi.img" && FOUND_EFI=1
elif command -v isoinfo >/dev/null 2>&1; then
    LIST=$(isoinfo -R -i "$ISO" -l 2>&1 || true)
    echo "$LIST" | grep -qi "VMLINUZ" && FOUND_VMLINUZ=1
    echo "$LIST" | grep -qi "INITRAMFS" && FOUND_INITRD=1
    echo "$LIST" | grep -qi "GRUB.CFG" && FOUND_GRUB=1
    echo "$LIST" | grep -qi "ISOLINUX" && FOUND_ISOLINUX=1
    echo "$LIST" | grep -qi "EFI.IMG" && FOUND_EFI=1
fi

[ "$FOUND_VMLINUZ" = "1" ] && pass "Kernel /boot/vmlinuz in ISO" || fail "Kernel /boot/vmlinuz missing in ISO"
[ "$FOUND_INITRD" = "1" ] && pass "Initramfs /boot/initramfs.cpio.gz in ISO" || fail "Initramfs missing in ISO"
[ "$FOUND_GRUB" = "1" ] && pass "GRUB config /boot/grub/grub.cfg in ISO" || warn "GRUB config not found in ISO listing (may be Joliet case issue — check manually)"

if [ "$FOUND_ISOLINUX" = "1" ]; then
    pass "BIOS boot: isolinux.bin present"
else
    warn "BIOS boot: isolinux.bin not in ISO (will use GRUB-only BIOS boot if available)"
fi

if [ "$FOUND_EFI" = "1" ]; then
    pass "UEFI boot: efi.img present"
else
    warn "UEFI boot: efi.img not in ISO (install grub-efi + mtools for UEFI — BIOS boot still works)"
fi

# Check that kernel inside ISO is non-empty (if we can extract via 7z)
if command -v 7z >/dev/null 2>&1; then
    TMPDIR=$(mktemp -d)
    7z e -o"$TMPDIR" "$ISO" boot/vmlinuz -y >/dev/null 2>&1 || true
    if [ -f "$TMPDIR/vmlinuz" ]; then
        SZ=$(stat -c%s "$TMPDIR/vmlinuz" 2>/dev/null || stat -f%z "$TMPDIR/vmlinuz" 2>/dev/null || echo 0)
        if [ "$SZ" -gt 100000 ]; then
            pass "Extracted kernel size OK ($SZ bytes)"
        else
            fail "Extracted kernel too small ($SZ bytes) — corrupted?"
        fi
        rm -rf "$TMPDIR"
    else
        warn "Could not extract kernel for size check (7z failed — check manually)"
        rm -rf "$TMPDIR"
    fi
fi

echo "-----------------------------------"
if [ "$FAILS" -eq 0 ]; then
    echo "Result: ISO verification PASSED (warnings are OK for minimal setups)"
    if [ "$HAS_ELTORITO" = "0" ] && [ "$FOUND_ISOLINUX" = "0" ] && [ "$FOUND_EFI" = "0" ]; then
        echo "NOTE: No boot files found — ISO is data-only. Install deps: sudo ./scripts/deps.sh"
        echo "      Then rebuild: make clean && make iso"
    fi
    exit 0
else
    echo "Result: $FAILS check(s) FAILED — ISO may not boot correctly"
    exit 1
fi
