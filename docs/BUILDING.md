# Building NovaOS

## 1. Install host dependencies

```sh
./scripts/deps.sh        # Debian/Ubuntu, Fedora, or Arch
# or: make deps
```

You need: `gcc make flex bison bc libssl-dev libelf-dev cpio gzip xz`,
plus `qemu-system-x86_64`, `grub`, `xorriso`, `mtools`, `dosfstools`,
`e2fsprogs`, `squashfs-tools`, `fdisk`.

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

## 3. Test without booting (fast sanity check)

```sh
make test
```

This runs the rootfs through `chroot` and checks BusyBox, init
scripts, NovaOS tools, users, and permissions. No QEMU needed.

## 4. Boot in QEMU

```sh
make run        # disk image
make run-iso    # live ISO
```

Login: `root` / `root` (tty1 auto-logs in as root).
From the live ISO, run `nova-install sda` to install to a disk.

## 5. Build individual pieces

```sh
make kernel       # kernel only
make busybox      # BusyBox only
make rootfs       # assemble rootfs
make initramfs    # initramfs only
make image        # disk image only
make iso          # ISO only
make clean        # remove build/ and out/
```

## Configuration

Override versions/jobs on the command line:

```sh
make all KERNEL_VERSION=v6.12 BUSYBOX_VERSION=1_37_0 JOBS=8
```

## Troubleshooting

- **`flex`/`bison`/`bc` missing** — kernel build fails early.
  Run `./scripts/deps.sh`.
- **`losetup` permission denied** — `build-image.sh` needs root;
  it re-runs itself with `sudo` automatically.
- **GRUB not found** — install `grub-pc`/`grub2-tools`/`grub`
  (see `scripts/deps.sh`), then rebuild the image/ISO.
- **QEMU black screen** — check the serial console: add
  `-nographic` to the QEMU command in `scripts/run-qemu.sh`, or
  pick the "serial console" GRUB entry.
