# NovaOS kernel

NovaOS uses the **Linux kernel** (default: `v6.9` from
[torvalds/linux](https://github.com/torvalds/linux)). The kernel is not
vendored in this repository — `scripts/build-kernel.sh` downloads it,
configures it, and builds `out/bzImage` plus loadable modules.

## Configuration

`novaos.config` is a **fragment** applied on top of `make tinyconfig`
(see the header of the file for the exact commands). It enables
everything NovaOS needs on x86_64: ext4/squashfs/overlayfs, initramfs,
virtio + AHCI storage, e1000 networking, framebuffer console, USB,
sound, and EFI.

## Building

```sh
make kernel            # from the repo root
# or directly:
./scripts/build-kernel.sh v6.9 $(nproc)
```

Host prerequisites: `gcc make flex bison bc libssl-dev libelf-dev`
(see `scripts/deps.sh`).

## Changing the kernel version

```sh
make kernel KERNEL_VERSION=v6.12
```

## Notes

- Modules are installed into `build/rootfs/lib/modules/<release>/`
  by the build script.
- Firmware (Wi-Fi/GPU blobs) is **not** included in v1 — see
  `docs/ARCHITECTURE.md` for the roadmap.
