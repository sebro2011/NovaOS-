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

<<<<<<< HEAD
=======
## What the kernel includes (complete as of 0.2.0-beta)

- **Core:** 64-bit, SMP, CGROUPS, SWAP/ZRAM/LZ4, THP, MEMCG (15 opts)
- **Boot:** EFI stub, ACPI, PCI, devtmpfs, initramfs (gzip/xz/lz4/zstd)
- **Storage:** SCSI, AHCI, NVMe, MMC/SDHCI, virtio-blk, ext4/squashfs/overlayfs/FAT/ISO9660
- **Net/WiFi:** e1000/e1000e/r8169, cfg80211, ath9k/ath10k, rtw88, iwlwifi/mvm, brcmfmac, rfkill
- **Display:** FB simple/vesa/efi, DRM virtio/i915/amdgpu/radeon/nouveau + backlight
- **Firmware:** FW_LOADER + XZ compress + cache (blobs via `make firmware`)
- **USB/Sound/RTC:** xHCI/EHCI/OHCI, storage/HID, HDA/USB audio, HPET

128 CONFIGs — verified builds on GitHub Actions (build-iso.yml, 56M ISO success 2026-12-10).

>>>>>>> 32a5f15 (docs: kernel part complete (0.2.0-beta) — 128 CONFIGs, firmware, docs)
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

<<<<<<< HEAD
- Modules are installed into `build/rootfs/lib/modules/<release>/`
  by the build script.
- Firmware (Wi-Fi/GPU blobs) is **not** included in v1 — see
  `docs/ARCHITECTURE.md` for the roadmap.
=======
- Modules are installed into `build/rootfs/lib/modules/<release>/` by the build script.
- Firmware blobs optional: `make firmware` (minimal 15M) or `make firmware-full` (200M) — see `docs/FIRMWARE.md`.
- Fix history: P0 tinyconfig deps, Kota 1 memory (swap/zram), Kota 3 WiFi/GPU/NVMe, build-kernel v-prefix bug fixed (2026-12-10).

## Verify

```sh
grep -c ^CONFIG_ kernel/novaos.config  # 128
```

>>>>>>> 32a5f15 (docs: kernel part complete (0.2.0-beta) — 128 CONFIGs, firmware, docs)
