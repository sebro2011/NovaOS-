# NovaOS

**NovaOS** is a tiny, fast, Linux-based operating system — built from
the Linux kernel, BusyBox, and a custom init system. It boots in
seconds, fits in ~50 MB (CLI) or ~230 MB with NOVA Desktop, and runs on bare metal or in QEMU.

```
        _  __
   /\  / |/ /  NovaOS 0.1.1 (Aurora)
  /  \/  /|  Kernel: Linux 6.9
 / /\  / /   Userland: BusyBox (static)
/ ____  /    Init: BusyBox init + rcS
\ \    \ \   Boot: GRUB2 / Syslinux
 \ \____\ \  Desktop: NOVA (JWM) — optional
  \______/
```

## Features

- **Linux kernel** (x86_64) — ext4, virtio, e1000, framebuffer console,
  USB, sound, EFI
- **BusyBox userland** — shell, core utilities, DHCP, web server,
  all in one static binary
- **Custom init system** — `inittab` + `rcS`/`rcK` + services
  (syslog, network, httpd, firewall, desktop)
- **Bootable everywhere** — disk image + live ISO, BIOS & UEFI (verified via `make verify-iso`)
- **NovaOS tools** — `nova-fetch`, `nova-pkg` (signed packages), `nova-install`, `nova-desktop`
- **NOVA Desktop (P4)** — lightweight JWM desktop, optional (`make desktop` / `make desktop-full`)
- **QEMU-ready** — `make run` boots in a VM in seconds; `make verify-boot` tests BIOS+UEFI

## Quick start

```sh
# 1. Install build dependencies + verify env
./scripts/deps.sh
make check-env

# 2. Build NovaOS (kernel + userland + ISO + disk image)
make all

# 3. Test without booting
make check   # test + verify-iso

# 4. Boot it in QEMU
make run              # disk image
make run-iso          # live ISO
make verify-boot      # automated BIOS+UEFI boot test

# 5. Optional: NOVA Desktop
make desktop          # overlay configs (2M)
# or
make desktop-full     # full X stack via apt (~180M)
make iso && make run-iso  # then run: nova-desktop (as nova)
```

Login: `root` / `root` (tty1 auto-logs in as root).
Default user: `nova` / `nova` (change via `passwd` — see Security).

From the live ISO (`make run-iso`), run `nova-install sda` to install
NovaOS onto a disk.

## Project layout

```
Makefile                  build system (make all / run / test / check / desktop)
kernel/                   kernel config fragment + docs
busybox/                  BusyBox config + docs
rootfs/                   root filesystem skeleton (etc/, usr/, home/)
  etc/init.d/             boot scripts + services (rcS, rcK, S01..., S04firewall)
  usr/bin/nova-*          NovaOS system tools
initramfs/                early-boot initramfs init script
boot/                     GRUB + Syslinux configs
scripts/                  build/run/deps/verify scripts
tools/                    rootfs + QEMU smoke tests (make test)
desktop/                  NOVA Desktop (JWM, Xorg, apps, wallpaper)
docs/                     architecture, building, installing, hardware, security guides
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md) — how NovaOS boots and is put together
- [Building](docs/BUILDING.md) — step-by-step build guide
- [Installing](docs/INSTALLING.md) — VM, USB stick, and bare-metal install
- [Hardware](docs/HARDWARE.md) — QEMU/bare-metal compatibility matrix
- [Security](docs/SECURITY.md) — audit, hardening, findings SEC-01..10
- [PC Boot Guide](docs/PC-BOOT-GUIDE.md) — Windows + Linux USB (Sinhala)
- [Report](docs/REPORT.md) — full file pilivela + code
- [NOVA Desktop](desktop/README.md) — desktop architecture and usage
- [OS Build Checklist](docs/OS_BUILD_CHECKLIST.md) — 8-step AI guide mapping
- [AI Prompt Pack](docs/AI_PROMPT_PACK.md) — copy-paste prompts for each step
- [Calamares Guide](docs/CALAMARES_GUIDE.md) — graphic installer plan

## Roadmap

- [x] 0.1.0 — CLI OS: kernel, BusyBox, init, DHCP, web server, installer
- [x] 0.1.1 — P0-P4: Build fix, BIOS/UEFI verify, QEMU HW tests, Security audit, NOVA Desktop P4.1
- [ ] 0.1.2 — Bare-metal test matrix + CI `make verify-iso` + firmware docs
- [ ] 0.2.0 — Optional firmware blobs (Wi-Fi/GPU) via `linux-firmware` addon
- [ ] 0.3.0 — ARM64 + UEFI Secure Boot docs
- [ ] 0.4.0 — Display manager + Wayland (labwc) experimental

## License

NovaOS is released under the [MIT License](LICENSE). The Linux kernel
and BusyBox are used under their respective licenses (GPLv2).
