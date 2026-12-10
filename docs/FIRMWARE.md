# Firmware Addon — Kota 3

> NovaOS 0.1.x CLI ISO is **firmware-free** (open, small). Bare-metal WiFi/GPU needs blobs.

## Why separate?

- `linux-firmware` ~400M, mostly non-free (Intel, Realtek, Broadcom, AMD). Bundling bloats ISO + license issue.
- QEMU needs none (virtio). Bare-metal laptops need ~15M WiFi subset.

## Quick start (on host, before `make iso`)

```sh
make rootfs              # build base rootfs first
./scripts/fetch-firmware.sh         # minimal WiFi ~15M -> build/rootfs/lib/firmware
./scripts/fetch-firmware.sh --all   # full GPU+WiFi ~200M
make iso                 # rebuild ISO with firmware included

# List / clean
./scripts/fetch-firmware.sh --list
./scripts/fetch-firmware.sh --clean
```

ISO size: CLI 80M -> minimal 95M -> full 250M.

## What’s included?

| Mode | Files | Size | Covers |
|------|-------|------|--------|
| minimal | iwlwifi-*.ucode, ath10k, rtw88/89, regulatory.db | ~15M | Intel AX200/AC9xxx, Atheros, Realtek 8821/8852 |
| --all | + amdgpu, radeon, i915, nouveau, brcm | ~200M | AMD/NVIDIA/Intel GPU + Broadcom |

## In NovaOS (live)

```sh
dmesg | grep firmware   # check loaded blobs
ls /lib/firmware/iwlwifi* | head
lspci -k | grep Network # see driver in use
iwctl station wlan0 scan # if iwd present (desktop-full)
```

## Alternative (OTA)

```sh
# Install firmware as package (future):
nova-pkg install https://github.com/sebro2011/NovaOS-/releases/download/v0.1.3/firmware-wifi.tar.gz
```

## License

Blobs are under `LICENCE.*` in `build/linux-firmware/`. Non-free — use at your discretion. NovaOS source remains MIT/GPLv2.

## Kernel config

`kernel/novaos.config` Kota 3 adds: `FW_LOADER`, `IWLWIFI`, `ATH10K`, `RTW88`, `BRCMFMAC`, `NVME`, `SD_MMC`, `DRM_I915/AMDGPU/RADEON/NOUVEAU`. All =y, fallback to built-in.

