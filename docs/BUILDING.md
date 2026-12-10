# Building NovaOS

## 1. Install host dependencies

```sh
./scripts/deps.sh        # Debian/Ubuntu, Fedora, or Arch
# or: make deps
make check-env            # verify without installing
```

You need: `gcc make flex bison bc libssl-dev libelf-dev cpio gzip xz`,
plus `qemu-system-x86_64`, `grub`, `xorriso`, `mtools`, `dosfstools`,
`e2fsprogs`, `squashfs-tools`, `fdisk`, `ovmf` (for UEFI).

## 2. Build everything

```sh
make all
```

This downloads the Linux kernel (`v6.9`) and BusyBox (`1_36_1`) from
GitHub, builds them, assembles the rootfs, and produces:

| Output | Description |
|---|---|
| `out/bzImage` | Linux kernel image |
| `out/initramfs.cpio.gz` | Early-boot initramfs |
| `out/novaos.img` | Bootable disk image (1 GB) |
| `out/novaos.iso` | Bootable live ISO |

The kernel build is the slow part (several minutes). Everything else
takes seconds.

Fresh clone? `make all` now builds kernel first (P0 fix).

## 3. Test without booting

```sh
make check-env   # verify host tools
make test        # chroot smoke tests (18 tests)
make check       # test + verify-iso
make verify-iso  # ISO structure (El Torito, kernel, isolinux/efi)
make verify-boot # QEMU BIOS+UEFI boot (needs qemu+ovmf)
```

No QEMU needed for `test`/`verify-iso`.

## 4. Boot in QEMU

```sh
make run        # disk image (BIOS)
make run-iso    # live ISO
make verify-boot # automated QEMU matrix (P2)
```

Login: `root` / `root` (tty1 auto-logs in as root).
From the live ISO, run `nova-install sda` to install to a disk.

## 5. Build individual pieces

```sh
make kernel       # kernel only
make busybox      # BusyBox only
make rootfs       # assemble rootfs (or rootfs-quick for sandbox)
make initramfs    # initramfs only
make image        # disk image only
make iso          # ISO only
make desktop      # NOVA Desktop overlay (configs, 2M)
make desktop-full # NOVA Desktop full X bundle (~180M, needs apt)
make clean        # remove build/ and out/
make distclean    # also remove out/build
make release      # Kota 2 OTA: out/release/vX.Y.Z/ + manifest.json (needs built rootfs)
```

See `desktop/README.md` for desktop details.

## 6. NOVA Desktop (P4)

```sh
make desktop        # light overlay — configs + wallpaper
make desktop-full   # full Xorg + JWM via apt (Debian/Ubuntu)
make iso && make run-iso
# in NovaOS: nova-desktop (as nova)
```

## Configuration

Override versions/jobs on the command line:

```sh
make all KERNEL_VERSION=v6.12 BUSYBOX_VERSION=1_37_0 JOBS=8
make desktop DESKTOP_MODE=--full
```

## Troubleshooting

- **`flex`/`bison`/`bc` missing** — kernel build fails early.
  Run `./scripts/deps.sh` or `make check-env`.
- **`losetup` permission denied** — `build-image.sh` needs root;
  it re-runs itself with `sudo` automatically.
- **GRUB not found** — install `grub-pc`/`grub2-tools`/`grub`
  (see `scripts/deps.sh`), then rebuild the image/ISO.
- **QEMU black screen** — check the serial console: add
  `-nographic` to the QEMU command in `scripts/run-qemu.sh`, or
  pick the "serial console" GRUB entry.
- **Desktop not starting** — `nova-desktop --check` in NovaOS; ensure `jwm` + `Xorg` installed.
