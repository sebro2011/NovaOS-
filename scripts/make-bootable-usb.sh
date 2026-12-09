#!/bin/sh
# make-bootable-usb.sh — NovaOS USB bootable karanna tool eka
# Usage: sudo ./scripts/make-bootable-usb.sh out/novaos.iso /dev/sdX
#        sudo ./scripts/make-bootable-usb.sh out/novaos.img /dev/sdX
#        ./scripts/make-bootable-usb.sh --dry-run out/novaos.iso /dev/sdX   # no write, just show what would happen
#
# SAFETY: This script will ERASE the target drive. Multiple checks prevent
# accidental use on the system drive or mounted partitions.
set -e

DRY_RUN=0
if [ "$1" = "--dry-run" ]; then
    DRY_RUN=1
    shift
fi

IMG="$1"
DEV="$2"

if [ -z "$IMG" ] || [ -z "$DEV" ]; then
  echo "Usage: sudo $0 [--dry-run] <out/novaos.iso|out/novaos.img> </dev/sdX>"
  echo "Example: sudo $0 out/novaos.iso /dev/sdb"
  echo "         $0 --dry-run out/novaos.iso /dev/sdb   # safety check only"
  echo ""
  echo "Available disks:"
  lsblk -d -o NAME,SIZE,MODEL,TRAN 2>/dev/null | grep -v loop || lsblk -d -o NAME,SIZE,MODEL 2>/dev/null | head -20
  exit 1
fi
[ -f "$IMG" ] || { echo "ERROR: File naha: $IMG - 'make iso' or 'make image' karanna"; exit 1; }
# Allow /dev/sdX, /dev/mmcblk0, /dev/nvme0n1 etc. — must be block device
[ -b "$DEV" ] || { echo "ERROR: Block device naha: $DEV"; echo "lsblk balala hari device eka denna (ex: /dev/sdb)"; exit 1; }

# --- Safety checks -----------------------------------------------------------
# 1. Must be run as root (for dd + lsblk)
if [ "$(id -u)" != "0" ]; then
    if [ "$DRY_RUN" = "1" ]; then
        echo "NOTE: Not root — dry-run will skip some checks"
    else
        echo "ERROR: sudo ekken run karanna! (erase needs root)"
        exec sudo "$0" "$@"
    fi
fi

# 2. Refuse to use system drive (where / is mounted)
ROOT_DEV=$(findmnt -n -o SOURCE / 2>/dev/null | sed 's/[0-9]*$//' | sed 's/p[0-9]*$//' || echo "")
# For NVMe: /dev/nvme0n1p2 -> /dev/nvme0n1 ; for sd: /dev/sda2 -> /dev/sda
if [ -n "$ROOT_DEV" ] && [ "$DEV" = "$ROOT_DEV" ]; then
    echo "ERROR: $DEV is the SYSTEM drive (where / is mounted)!"
    echo "       Root device: $ROOT_DEV — refusing to erase it."
    echo "       Use a USB stick, not your main disk."
    exit 1
fi

# 3. Refuse if any partition of DEV is mounted (e.g., /home on sda)
if mount | grep -q "^$DEV"; then
    echo "ERROR: $DEV or its partitions are currently mounted:"
    mount | grep "^$DEV"
    echo "       Unmount first or use a different drive."
    exit 1
fi
# Also check child partitions via lsblk MOUNTPOINT
if lsblk -n -o MOUNTPOINT "$DEV" 2>/dev/null | grep -q "/"; then
    echo "ERROR: $DEV contains mounted filesystems — refusing."
    lsblk -o NAME,MOUNTPOINT,SIZE "$DEV" 2>/dev/null
    exit 1
fi

# 4. Check device vs image size
IMG_SIZE=$(stat -c%s "$IMG" 2>/dev/null || stat -f%z "$IMG" 2>/dev/null || echo 0)
DEV_SIZE=$(blockdev --getsize64 "$DEV" 2>/dev/null || echo 0)
if [ "$IMG_SIZE" -gt 0 ] && [ "$DEV_SIZE" -gt 0 ]; then
    if [ "$IMG_SIZE" -gt "$DEV_SIZE" ]; then
        echo "ERROR: Image ($(numfmt --to=iec "$IMG_SIZE" 2>/dev/null || echo "$IMG_SIZE bytes")) larger than device ($(numfmt --to=iec "$DEV_SIZE" 2>/dev/null || echo "$DEV_SIZE bytes"))"
        exit 1
    fi
    # Warn if device is huge (likely system disk)
    if [ "$DEV_SIZE" -gt $((128 * 1024 * 1024 * 1024)) ]; then
        echo "WARNING: $DEV is very large ($(numfmt --to=iec "$DEV_SIZE" 2>/dev/null || echo "$DEV_SIZE")) — double-check it's a USB, not a data drive!"
    fi
fi

# 5. Check if device looks like a USB (TRAN=usb) — warning if not
if command -v lsblk >/dev/null 2>&1; then
    TRAN=$(lsblk -d -n -o TRAN "$DEV" 2>/dev/null || echo "")
    if [ -n "$TRAN" ] && [ "$TRAN" != "usb" ]; then
        echo "WARNING: $DEV TRAN=$TRAN (not usb) — ensure it's the correct USB stick!"
    fi
fi

echo "=================================================="
echo " NovaOS -> USB Bootable"
echo " Image : $IMG ($(du -h "$IMG" | cut -f1), $(numfmt --to=iec "$IMG_SIZE" 2>/dev/null || echo "$IMG_SIZE bytes"))"
echo " Target: $DEV ($(numfmt --to=iec "$DEV_SIZE" 2>/dev/null || echo "$DEV_SIZE bytes") — ALL DATA WILL BE ERASED!)"
echo "=================================================="
echo "Details for $DEV:"
lsblk -o NAME,SIZE,MODEL,FSTYPE,MOUNTPOINT,LABEL "$DEV" 2>/dev/null | head -20
echo ""
# Show partition table
if command -v fdisk >/dev/null 2>&1; then
    echo "Current partition table:"
    fdisk -l "$DEV" 2>/dev/null | head -10
    echo ""
fi

if [ "$DRY_RUN" = "1" ]; then
    echo "[DRY-RUN] Would write $IMG -> $DEV (no data written)"
    echo "[DRY-RUN] Safety checks PASSED — run without --dry-run to actually write"
    exit 0
fi

echo "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
echo " YOU ARE ABOUT TO ERASE $DEV"
echo " Type the FULL phrase to confirm: YES-ERASE-$(basename "$DEV")"
echo " (or Ctrl+C to abort)"
echo "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
read -r CONFIRM
EXPECTED="YES-ERASE-$(basename "$DEV")"
if [ "$CONFIRM" != "$EXPECTED" ]; then
    echo "Abort! Expected '$EXPECTED', got '$CONFIRM'"
    exit 1
fi

# Second confirmation: show again and require Enter
echo ""
echo "Last chance — press ENTER to proceed, Ctrl+C to cancel"
read -r _dummy

echo "Writing $IMG -> $DEV ... (minute ekak wage yai)"
# Unmount auto-mounted partitions (UDisks etc.)
for p in "${DEV}"* "${DEV}"p*; do
    umount "$p" 2>/dev/null || true
done
# Ensure no process holds the device
if command -v fuser >/dev/null 2>&1; then
    fuser -k "$DEV" 2>/dev/null || true
fi

# Write with dd, fallback to cp if dd not available
if command -v dd >/dev/null 2>&1; then
    dd if="$IMG" of="$DEV" bs=4M status=progress conv=fsync 2>&1 || dd if="$IMG" of="$DEV" bs=4M conv=fsync
else
    cat "$IMG" > "$DEV"
fi
sync
# Re-read partition table
partprobe "$DEV" 2>/dev/null || blockdev --rereadpt "$DEV" 2>/dev/null || true

echo ""
echo "SUCCESS! USB bootable ready: $DEV"
echo "Verify:  lsblk -o NAME,SIZE,FSTYPE,LABEL $DEV"
lsblk -o NAME,SIZE,FSTYPE,LABEL "$DEV" 2>/dev/null | head -10
echo ""
echo "Next steps:"
echo "1. PC restart karala BIOS/UEFI yanna (F2/F12/DEL)"
echo "2. Boot order -> USB first danna"
echo "3. Secure Boot OFF karanna (NovaOS not signed)"
echo "4. Save & Exit -> NovaOS boot vei"
echo ""
echo "To verify ISO before flashing:  make verify-iso"
