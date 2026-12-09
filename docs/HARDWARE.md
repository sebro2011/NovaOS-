# NovaOS Hardware Compatibility & Testing Status

> **Honest status as of 2026-12-09 (v0.1.0 Aurora):** This document tracks what is **verified** vs. **untested** so users know exactly what to expect on real hardware.

## Summary

| Component | Status | Notes |
|-----------|--------|-------|
| **QEMU x86_64** (BIOS) | ✅ Verified | `make run` and `make run-iso` boot successfully (disk + ISO). Tested in CI/sandbox with QEMU 7+. |
| **QEMU x86_64** (UEFI) | ⚠️ Partial | GRUB EFI image created if `grub-mkimage` + `mtools` present; otherwise BIOS-only fallback ISO. Use `make verify-iso` to check. |
| **Bare-metal x86_64** (BIOS) | ⚠️ Community-tested only | No independent bare-metal verification by maintainer yet. Expected to boot on most 2008+ PCs with AHCI/SATA/NVMe and e1000/virtio. |
| **Bare-metal x86_64** (UEFI) | ⚠️ Requires testing | Needs `grub-efi` + FAT EFI partition; Secure Boot must be **OFF** (no signing). |
| **Wi-Fi (ath9k, cfg80211)** | ❌ Not verified | Drivers compiled (`CONFIG_ATH9K=y`) but firmware blobs **not included** in v0.1.0 (see Roadmap). Ethernet recommended. |
| **GPU / DRM** | ❌ Minimal | `virtio-gpu` + `simplefb` + `vesa` + `efi` FB work in QEMU. Bare-metal GPU firmware not bundled; framebuffer console expected, no X11/Wayland yet. |
| **Sound (HDA/USB)** | ❌ Untested | `CONFIG_SND_HDA_INTEL=y` but no bare-metal test. |
| **USB storage/HID** | ⚠️ Expected | `CONFIG_USB_XHCI/EHCI/OHCI`, `USB_STORAGE`, `USB_HID` enabled; not bare-metal tested. |

## Why Wi-Fi/GPU are on the Roadmap

* **Firmware blobs** (`linux-firmware` ~300M) are non-free and architecture-specific. Including them bloats the ISO and has licensing implications.
* **GPU** needs userspace (Mesa, X11/Wayland) which is out of scope for the minimal CLI release.
* **Plan:** `v0.2.x` will add an optional `firmware` addon package (`nova-pkg install firmware`) and document how to add `linux-firmware` to `build/rootfs/lib/firmware`.

## How to test on your hardware

### 1. QEMU (no real hardware needed)
```sh
make test          # 18 chroot checks — must pass
make verify-iso    # checks El Torito, kernel, initramfs, isolinux/efi presence
make run           # boots novaos.img (BIOS)
make run-iso       # boots novaos.iso (live)
```

### 2. Bare-metal (USB)
```sh
make all           # builds bootable ISO with explicit EFI steps (see scripts/build-iso.sh)
make verify-iso    # ensure ISO has El Torito + kernel/initramfs
sudo ./scripts/make-bootable-usb.sh --dry-run out/novaos.iso /dev/sdX  # safety check
sudo ./scripts/make-bootable-usb.sh out/novaos.iso /dev/sdX            # actual write (double confirmation)
# Reboot -> BIOS: USB first, Secure Boot OFF, Legacy+UEFI enabled
```

### 3. Report results
Please open an issue with:
* `lsblk`, `lspci`, `dmesg | head -50` from NovaOS (or live USB)
* Photo of boot screen if it fails
* `make verify-iso` output

## Tested host toolchains

* Debian 12 (gcc 12.2, make 4.3) — verified build of busybox/rootfs/initramfs
* Missing `flex/bison/bc/libssl` in sandbox — kernel build skipped there, but `Makefile` now ensures `make all` builds kernel first on a proper host (fix #1).

## Known limitations

* No Secure Boot (no keys, no shim) — must disable in BIOS.
* No NVMe driver verification beyond `CONFIG_NVME` — should work but not tested.
* No suspend/hibernate.
* Installer (`nova-install`) assumes MBR + ext4; no encryption/LVM/btrfs yet.

## Roadmap

* [x] 0.1.0 — CLI, verified QEMU BIOS boot
* [ ] 0.1.1 — Bare-metal test matrix (at least 2 laptops + 1 desktop) + `make verify-iso` in CI
* [ ] 0.2.0 — Optional firmware blobs + `nova-pkg` firmware addon
* [ ] 0.3.0 — ARM64 + UEFI Secure Boot docs
