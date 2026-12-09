# NovaOS

**NovaOS** is a tiny, fast, Linux-based operating system — built from
the Linux kernel, BusyBox, and a custom init system. It boots in
seconds, fits in ~50 MB, and runs on bare metal or in QEMU.

```
        _  __
   /\  / |/ /  NovaOS 0.1.0 (Aurora)
  /  \/  /|
 / /\  / /   Kernel: Linux 6.9
/ ____  /    Userland: BusyBox (static)
\ \    \ \   Init: BusyBox init + rcS
 \ \____\ \  Boot: GRUB2 / Syslinux
  \______/
```

## Features

- **Linux kernel** (x86_64) — ext4, virtio, e1000, framebuffer console,
  USB, sound, EFI
- **BusyBox userland** — shell, core utilities, DHCP, web server,
  all in one static binary
- **Custom init system** — `inittab` + `rcS`/`rcK` + services
  (syslog, network, httpd)
- **Bootable everywhere** — disk image + live ISO, BIOS & UEFI
- **NovaOS tools** — `nova-fetch`, `nova-pkg` (package manager),
  `nova-install` (disk installer), `nova-update`, `nova-useradd`
- **QEMU-ready** — `make run` boots in a VM in seconds

## Quick start

```sh
# 1. Install build dependencies
./scripts/deps.sh

# 2. Build NovaOS (kernel + userland + ISO + disk image)
make all

# 3. Boot it in QEMU
make run
```

Login: `root` / `root` (tty1 auto-logs in as root).
Default user: `nova` / `nova`.

From the live ISO (`make run-iso`), run `nova-install sda` to install
NovaOS onto a disk.

## Project layout

```
Makefile                  build system (make all / run / test / clean)
kernel/                   kernel config fragment + docs
busybox/                  BusyBox config + docs
rootfs/                   root filesystem skeleton (etc/, usr/, home/)
  etc/init.d/             boot scripts + services (rcS, rcK, S01...)
  usr/bin/nova-*          NovaOS system tools
initramfs/                early-boot initramfs init script
boot/                     GRUB + Syslinux configs
scripts/                  build/run/deps scripts
tools/                    rootfs smoke tests (make test)
docs/                     architecture, building, installing guides
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md) — how NovaOS boots and is put together
- [Building](docs/BUILDING.md) — step-by-step build guide
- [Installing](docs/INSTALLING.md) — VM, USB stick, and bare-metal install

## Roadmap

- [x] 0.1.0 — CLI OS: kernel, BusyBox, init, DHCP, web server, installer
- [ ] Firmware blobs (Wi-Fi/GPU)
- [ ] ARM64 port
- [ ] Graphical desktop
- [ ] Online package repository

## License

NovaOS is released under the [MIT License](LICENSE). The Linux kernel
and BusyBox are used under their respective licenses (GPLv2).
