#!/bin/sh
# deps.sh — install NovaOS host build dependencies.
# Detects the package manager and installs everything needed to build
# the kernel, BusyBox, disk image and ISO, and to run QEMU tests.
# Usage: sudo ./scripts/deps.sh [--check]  (--check just verifies, no install)
set -e

if [ "$1" = "--check" ]; then
    exec ./scripts/check-env.sh
fi

if command -v apt-get >/dev/null 2>&1; then
    echo "==> Debian/Ubuntu"
    sudo apt-get update
    sudo apt-get install -y \
        build-essential libncurses-dev flex bison bc \
        libssl-dev libelf-dev cpio gzip xz-utils \
        qemu-system-x86 qemu-system-x86-64 ovmf \
        grub-pc grub-efi-amd64-bin xorriso mtools dosfstools \
        e2fsprogs squashfs-tools fdisk genisoimage 7zip \
        curl wget ca-certificates
elif command -v dnf >/dev/null 2>&1; then
    echo "==> Fedora/RHEL"
    sudo dnf install -y \
        gcc make ncurses-devel flex bison bc \
        openssl-devel elfutils-libelf-devel cpio gzip xz \
        qemu-system-x86 qemu-system-x86_64 OVMF \
        grub2-tools grub2-efi-x64 xorriso mtools dosfstools \
        e2fsprogs squashfs-tools util-linux genisoimage p7zip \
        curl wget ca-certificates
elif command -v pacman >/dev/null 2>&1; then
    echo "==> Arch Linux"
    sudo pacman -Syu --noconfirm \
        base-devel ncurses flex bison bc openssl elfutils cpio gzip xz \
        qemu-full ovmf grub xorriso mtools dosfstools e2fsprogs squashfs-tools util-linux \
        cdrtools p7zip curl wget ca-certificates
else
    echo "Unknown package manager. Install manually:"
    echo "  gcc make flex bison bc libssl-dev libelf-dev cpio gzip xz"
    echo "  qemu-system-x86_64 grub xorriso mtools dosfstools e2fsprogs squashfs-tools ovmf"
    exit 1
fi

echo "Dependencies installed. Verifying..."
./scripts/check-env.sh || true
echo "Now run:  make all"
