#!/bin/sh
# build-image.sh — create a bootable NovaOS disk image (out/novaos.img).
# Layout (MBR):  p1 = 512M /boot (ext4), p2 = rest / (ext4).
# Requires: sfdisk/fdisk, mkfs.ext4, loop-mount privileges (run with sudo
# or as root). The image boots in QEMU:  make run
set -e
cd "$(dirname "$0")/.."

BUILD=build
OUT=out
ROOTFS="$BUILD/rootfs"
IMG="$OUT/novaos.img"
SIZE_MB=1024

[ -d "$ROOTFS" ] || { echo "Rootfs missing — run 'make rootfs' first."; exit 1; }
[ -f "$OUT/bzImage" ] || { echo "Kernel missing — run 'make kernel' first."; exit 1; }
[ -f "$OUT/initramfs.cpio.gz" ] || { echo "Initramfs missing — run 'make initramfs' first."; exit 1; }

if [ "$(id -u)" != "0" ]; then
    echo "build-image.sh needs root (loop mounts). Re-running with sudo..."
    exec sudo "$0" "$@"
fi

mkdir -p "$OUT"
echo "==> Creating $IMG (${SIZE_MB}M) ..."
rm -f "$IMG"
dd if=/dev/zero of="$IMG" bs=1M count="$SIZE_MB" status=none

echo "==> Partitioning (MBR: 512M boot + root) ..."
sfdisk "$IMG" <<'EOF' || fdisk "$IMG" <<'EOF2'
label: dos
unit: sectors

novaos-boot : start=        2048, size=     1048576, type=83, bootable
novaos-root : start=     1050624, type=83
EOF
o
n
p
1
2048
+512M
a
n
p
2
1050624

w
EOF2

MNT=$(mktemp -d)
cleanup() { umount "$MNT/boot" 2>/dev/null; umount "$MNT" 2>/dev/null; rmdir "$MNT" 2>/dev/null; }
trap cleanup EXIT

echo "==> Formatting partitions ..."
LOOP=$(losetup -f --show -P "$IMG")
echo "    loop device: $LOOP"
mkfs.ext4 -F "${LOOP}p1" >/dev/null
mkfs.ext4 -F "${LOOP}p2" >/dev/null

echo "==> Mounting + copying rootfs ..."
mount "${LOOP}p2" "$MNT"
mkdir -p "$MNT/boot"
mount "${LOOP}p1" "$MNT/boot"

cp -a "$ROOTFS/." "$MNT/"
cp "$OUT/bzImage" "$MNT/boot/vmlinuz"
cp "$OUT/initramfs.cpio.gz" "$MNT/boot/initramfs.cpio.gz"

echo "==> Writing fstab + GRUB config ..."
cat > "$MNT/etc/fstab" <<'EOF'
/dev/sda1 /boot ext4 defaults 0 2
/dev/sda2 / ext4 defaults 0 1
proc /proc proc defaults 0 0
sysfs /sys sysfs defaults 0 0
devtmpfs /dev devtmpfs defaults 0 0
devpts /dev/pts devpts defaults 0 0
tmpfs /run tmpfs defaults 0 0
tmpfs /dev/shm tmpfs defaults 0 0
EOF
mkdir -p "$MNT/boot/grub"
cp boot/grub.cfg "$MNT/boot/grub/grub.cfg"

echo "==> Installing GRUB to the image ..."
if command -v grub-install >/dev/null 2>&1; then
    grub-install --boot-directory="$MNT/boot" --modules="part_msdos ext2 biosdisk" "$LOOP" >/dev/null 2>&1 || \
        echo "    (grub-install reported an issue — image may need manual GRUB setup)"
else
    echo "    grub-install not found — install GRUB manually (see docs/INSTALLING.md)"
fi

sync
cleanup; trap - EXIT
losetup -d "$LOOP" 2>/dev/null || true

echo "Disk image ready: $IMG ($(du -h "$IMG" | cut -f1))"
echo "Boot it with:  make run"
