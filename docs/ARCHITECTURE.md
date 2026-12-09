# NovaOS Architecture

NovaOS 0.1.0 "Aurora" is a small, complete Linux-based operating system.
It is built from three layers:

```
┌─────────────────────────────────────────────────────────┐
│  User tools: nova-fetch, nova-pkg, nova-install, ...    │
│  Shell: BusyBox ash  •  Web server: BusyBox httpd       │
├─────────────────────────────────────────────────────────┤
│  Userland: BusyBox (static) — init, login, DHCP, utils  │
│  Init system: BusyBox init + /etc/inittab + rcS/rcK     │
├─────────────────────────────────────────────────────────┤
│  Kernel: Linux (x86_64) — ext4, virtio, e1000, FB, USB  │
└─────────────────────────────────────────────────────────┘
```

## Boot sequence

1. **GRUB2** (or Syslinux on ISO) loads `vmlinuz` + `initramfs.cpio.gz`
   from `/boot/`.
2. The kernel unpacks the **initramfs** and runs `/init` as PID 1.
3. `initramfs/init` mounts `/proc`, `/sys`, `/dev`, finds the real root
   device (from `root=` on the kernel cmdline, or by probing common
   disk names), mounts it on `/newroot`, and `switch_root`s into it.
4. **BusyBox init** starts as PID 1 on the real root, reads
   `/etc/inittab`, and runs `/etc/init.d/rcS` (sysinit).
5. `rcS` mounts filesystems (`/etc/fstab`), loads modules
   (`/etc/modules`), sets hostname/sysctl, then starts services
   `/etc/init.d/S*` in order:
   - `S01syslog` — syslogd + klogd
   - `S02network` — DHCP via udhcpc
   - `S03httpd` — web server on port 80
   - `S10nova` — housekeeping
6. `inittab` spawns `login` on tty1–tty6. tty1 auto-logs in as root
   (live-session convenience); the rest prompt for credentials.

Shutdown runs `/etc/init.d/rcK`: services stop in reverse order,
filesystems unmount, and the kernel halts/reboots.

## Filesystem layout

| Path | Contents |
|---|---|
| `/bin`, `/sbin` | BusyBox applets (symlinks to the static binary) |
| `/etc` | System config: inittab, fstab, passwd, services |
| `/etc/init.d` | Boot/shutdown scripts + services |
| `/usr/bin` | NovaOS tools (`nova-*`) |
| `/usr/share/www` | Web server docroot |
| `/home/nova` | Default user home |
| `/lib/modules` | Loadable kernel modules |
| `/boot` | Kernel + initramfs + GRUB config |

## Design choices

- **No systemd.** BusyBox init + shell scripts keep the system tiny
  (~50 MB installed) and easy to understand/modify.
- **Static BusyBox.** One binary, no libc dependency issues; the same
  rootfs works on any x86_64 machine.
- **ext4 everywhere.** Simple, reliable, supported by the installer
  and GRUB. Live ISO uses squashfs for the rootfs.
- **tinyconfig-based kernel.** Small attack surface and fast builds;
  `kernel/novaos.config` adds only what NovaOS needs.

## Testing status (honest)

* **QEMU BIOS:** verified (`make run` / `make run-iso` + `make verify-iso`)
* **Bare-metal:** not independently verified by maintainer yet — community reports welcome
* **Wi-Fi/GPU firmware:** not included (see `docs/HARDWARE.md`)

## Roadmap

- [x] 0.1.0 — CLI OS: kernel, BusyBox, init, DHCP, web server, installer (QEMU verified)
- [ ] 0.1.1 — Bare-metal test matrix + CI `make verify-iso`
- [ ] 0.2.0 — Optional firmware blobs (Wi-Fi/GPU) via `linux-firmware` addon
- [ ] 0.3.0 — ARM64 (aarch64) port
- [ ] 0.4.0 — Graphical desktop (framebuffer / X11 / Wayland)
- [ ] `nova-pkg` online repository + signed packages
- [ ] UEFI + Secure Boot support (currently requires Secure Boot OFF)
