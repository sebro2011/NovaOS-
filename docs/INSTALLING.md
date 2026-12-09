# Installing NovaOS

## Option A — Try it in a VM (recommended first)

```sh
make run        # disk image in QEMU
make run-iso    # live ISO in QEMU
```

## Option B — Install from the live ISO

1. Boot the live ISO (USB stick or VM).
2. Log in as `root` (tty1 auto-logs in).
3. Run the installer:

```sh
nova-install sda
```

Type the disk name (`sda`) to confirm — **all data on that disk is
erased**. The installer partitions the disk (512M `/boot` + root),
formats it as ext4, copies the system, writes `/etc/fstab`, and
installs GRUB.

4. Reboot and remove the live media. NovaOS boots from the disk.

## Option C — Write the disk image to a USB stick

```sh
sudo dd if=out/novaos.img of=/dev/sdX bs=4M status=progress
sync
```

Replace `sdX` with your USB stick (check with `lsblk`). The image is
pre-partitioned and contains a complete NovaOS system — just boot it.

## Option D — Write the ISO to a USB stick

```sh
sudo dd if=out/novaos.iso of=/dev/sdX bs=4M status=progress
sync
```

Boot from USB, then use `nova-install` (Option B) to install.

## Default accounts

| User | Password | Notes |
|---|---|---|
| `root` | `root` | Full control; tty1 auto-login |
| `nova` | `nova` | Normal user |

**Change these passwords** after installing: `passwd` (as root) or
`passwd <user>`.

## First steps in NovaOS

```sh
nova-fetch        # system info + logo
nova-pkg list     # installed packages
ls /usr/bin       # all NovaOS tools
cat /home/nova/WELCOME.txt
```

## GRUB setup (manual, if the installer couldn't install it)

If `grub-install` was unavailable during install, boot any Linux
live system, mount the NovaOS root, and run:

```sh
grub-install --boot-directory=/mnt/boot /dev/sdX
grub-mkconfig -o /mnt/boot/grub/grub.cfg
```

`boot/grub.cfg` in this repo is a ready-made config — copy it to
`/boot/grub/grub.cfg` on the target disk.
