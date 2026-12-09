#!/bin/sh
# deps.sh — install NovaOS host build dependencies.
# Detects the package manager and installs everything needed to build
# the kernel, BusyBox, disk image and ISO, and to run QEMU tests.
set -e

if command -v apt-get >/dev/null 2>&1; then
    echo "==> Debian/Ubuntu"
    sudo apt-get update
    sudo apt-get install -y \
        build-essential libncurses-dev flex bison bc \
        libssl-dev libelf-dev cpio gzip xz-utils \
        qemu-system-x86 grub-pc xorriso mtools dosfstools \
        e2fsprogs squashfs-tools fdisk
elif command -v dnf >/dev/null 2>&1; then
    echo "==> Fedora/RHEL"
    sudo dnf install -y \
        gcc make ncurses-devel flex bison bc \
        openssl-devel elfutils-libelf-devel cpio gzip xz \
        qemu-system-x86_64 grub2-tools xorriso mtools dosfstools \
        e2fsprogs squashfs-tools util-linux
elif command -v pacman >/dev/null 2>&1; then
    echo "==> Arch Linux"
    sudo pacman -Syu --noconfirm \
        base-devel ncurses flex bison bc openssl elfutils cpio gzip xz \
        qemu-full grub xorriso mtools dosfstools e2fsprogs squashfs-tools util-linux
else
    echo "Unknown package manager. Install manually:"
    echo "  gcc make flex bison bc libssl-dev libelf-dev cpio gzip xz"
    echo "  qemu-system-x86_64 grub xorriso mtools dosfstools e2fsprogs squashfs-tools"
    exit 1
fi

echo "Dependencies installed. Now run:  make all"
