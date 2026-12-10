# NovaOS — PC eke Bootable OS vidihata hadanna Guide (Sinhala)

## 1. Meke PC bootable venna puluwan da?
Ow. NovaOS hadala thiyenne **bare metal PC** ekaka boot vennama:
* **BIOS + UEFI** boot support (`boot/grub.cfg` + `boot/syslinux.cfg`)
* **MBR partition**: 512M `/boot` (ext4, bootable) + rest `/` (ext4)
* Kernel eke `ext4`, `AHCI`, `virtio`, `e1000`, `USB`, `FB` drivers built-in

---

## 2. Oya PC eke karanna ona de

### Step A — Repo clone + deps install
```bash
git clone https://github.com/sebro2011/NovaOS- 
cd NovaOS-
git checkout arena/536583a3-novaos   # me branch eka

# Debian/Ubuntu:
sudo ./scripts/deps.sh
# Fedora: sudo dnf install gcc make flex bison bc libssl-dev libelf-dev cpio qemu grub xorriso mtools ...
# Arch:   sudo pacman -Syu base-devel flex bison ...
```

### Step B — Build karanna (minute 10-20 yanawa, kernel nisa)
```bash
make all               # kernel (bzImage) + busybox + rootfs + initramfs + novaos.iso + novaos.img

# build vela balanna:
ls -lh out/
# out/bzImage          <- kernel
# out/initramfs.cpio.gz<- initramfs 1.2M
# out/novaos.iso       <- Live ISO (USB vala danna)
# out/novaos.img       <- Disk image (1GB, direct DD karanna)
```
Test karanna (QEMU nathuwa): `make test` -> 18/18 PASS enna ona
QEMU vala test karanna: `make run-iso` (ISO) / `make run` (img)

### Step C — USB bootable hadanna (3 vidiyak)

**Option 1: Script ekken (easiest + safest)**
```bash
lsblk -d -o NAME,SIZE,MODEL   # USB eka hoyanna, ex: sdb 7.5G
# Dry-run to check safety (no write):
sudo ./scripts/make-bootable-usb.sh --dry-run out/novaos.iso /dev/sdb
# Actual write needs double confirmation:
sudo ./scripts/make-bootable-usb.sh out/novaos.iso /dev/sdb
# Type: YES-ERASE-sdb  -> ENTER -> writes
```

**Option 2: Linux manual (dd) — only if you know what you are doing**
```bash
lsblk -d -o NAME,SIZE,MODEL,MOUNTPOINT  # confirm USB, NOT sda!
# Safety: run dry-run first:
sudo ./scripts/make-bootable-usb.sh --dry-run out/novaos.iso /dev/sdX
# Then manual dd if you prefer:
sudo dd if=out/novaos.iso of=/dev/sdX bs=4M status=progress conv=fsync
sync
# sdX = USB (sdb, sdc...) - sda NEMEI! lsblk balala confirm karanna
# img ekath puluwan: sudo dd if=out/novaos.img of=/dev/sdX bs=4M status=progress
```

**Option 3: Windows (Rufus)**
1. https://rufus.ie valin Rufus download
2. USB gahanna -> Rufus open
3. Device: USB select, Boot selection: `out/novaos.iso` select
4. Partition scheme: MBR, Target: BIOS or UEFI, File system: FAT32
5. START -> DD mode (Rufus ahumadi) -> OK
6. Verify: `make verify-iso` before burning is recommended

---

## 3. PC eke BIOS/UEFI settings
USB gahala PC restart -> **F2 / F12 / DEL / ESC** (PC model anuwa) obala BIOS yanna:
1. **Boot Order** -> USB first
2. **Secure Boot = Disabled** (NovaOS signed naha)
3. **Boot Mode = Legacy/BIOS or UEFI+Legacy** (GRUB2 dekama support)
4. **Save & Exit**

## 4. NovaOS boot vela passe
* GRUB menu 5 sec: `NovaOS` select -> kernel + initramfs load -> initramfs `/dev/sda2` hoyala switch_root
* Login: `root / root` (auto-login tty1) | `nova / nova`
* Test: `nova-fetch`, `nova-pkg list`, `cat /home/nova/WELCOME.txt`

### Permanent install (USB nathuwa PC eke HDD/SSD ekata)
Live USB eken boot vela:
```bash
nova-install sda   # sda kiyala type karala confirm - okkoma data delete!
reboot
```
`sda` = main disk (nvme nam nvme0n1). `lsblk` balala hari disk eka denna.

---

## 5. Troubleshooting

| Prashnaya | Visaduma |
|-----------|----------|
| USB boot venne naha | BIOS boot order USB first da? Secure Boot OFF da? ISO DD mode vala burn kala da? |
| Black screen | GRUB vala `NovaOS (serial console)` try karanna; cable check |
| Kernel missing error | `make kernel` karala `out/bzImage` hadala thiyenna ona -> `make all` complete kala da? |
| Login enne naha | tty1 auto-login, 10 sec inna; naththam tty2-6 vala `root/root` gahanna |
| WiFi vada karanne naha | Kota3: `./scripts/fetch-firmware.sh && make iso` (see docs/FIRMWARE.md) — minimal 15M Intel/Atheros/Realtek |
| Screen flicker / GPU | Kota3: `DRM_I915/AMDGPU` built-in, need `fetch-firmware.sh --all` for amdgpu/radeon firmware |
| Secure Boot error | Must OFF (no shim yet) — BIOS > Secure Boot > Disabled. 0.1.3 docs in progress |

---

## 6. Quick cheat sheet
```bash
make clean && make all && ls -lh out/novaos.iso
sudo ./scripts/make-bootable-usb.sh out/novaos.iso /dev/sdb  # Linux
# Windows: Rufus -> novaos.iso -> MBR -> START
```

Hadala iwarai! USB gahala reboot karanna -> NovaOS boot vei. Kisi prashnayak thiyanavanam `docs/REPORT.md` + `make test` output eka ekka issue danna.
