#!/bin/sh
# make-bootable-usb.sh — NovaOS USB bootable karanna tool eka
# Usage: sudo ./scripts/make-bootable-usb.sh out/novaos.iso /dev/sdX
#        sudo ./scripts/make-bootable-usb.sh out/novaos.img /dev/sdX
# WARNING: /dev/sdX vala thiyena okkoma data delete venava!
set -e
IMG="$1"
DEV="$2"
if [ -z "$IMG" ] || [ -z "$DEV" ]; then
  echo "Usage: sudo $0 <out/novaos.iso|out/novaos.img> </dev/sdX>"
  echo "Example: sudo $0 out/novaos.iso /dev/sdb"
  echo ""
  echo "Available disks:"
  lsblk -d -o NAME,SIZE,MODEL | grep -v loop
  exit 1
fi
[ -f "$IMG" ] || { echo "File naha: $IMG - make iso/img karanna"; exit 1; }
[ -b "$DEV" ] || { echo "Block device naha: $DEV"; exit 1; }
if [ "$(id -u)" != "0" ]; then echo "sudo ekken run karanna!"; exec sudo "$0" "$@"; fi
echo "=================================================="
echo " NovaOS -> USB Bootable"
echo " Image : $IMG ($(du -h "$IMG" | cut -f1))"
echo " Target: $DEV - MUKUTH DATA DELETE VENAVA!"
echo "=================================================="
lsblk "$DEV" 2>/dev/null | head -5
echo ""
echo "Confirm karanna device name type karanna (ex: sdb) athava Ctrl+C:"
read -r CONFIRM
BASE=$(basename "$DEV")
[ "$CONFIRM" = "$BASE" ] || { echo "Abort! Name match vune naha."; exit 1; }
echo "Writing $IMG -> $DEV ... (minute ekak wage yai)"
# Unmount auto-mounted partitions
for p in ${DEV}* ${DEV}p*; do umount "$p" 2>/dev/null || true; done
dd if="$IMG" of="$DEV" bs=4M status=progress conv=fsync
sync
echo ""
echo "Done! USB bootable ready."
echo "1. PC restart karala BIOS/UEFI yanna (F2/F12/DEL)"
echo "2. Boot order -> USB first danna"
echo "3. Secure Boot OFF karanna"
echo "4. Save & Exit -> NovaOS boot vei"
