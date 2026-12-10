# NovaOS — OS Build Checklist (8-Step Guide Mapping)

> Oya share karapu AI + Linux OS guide eke steps 8ma NovaOS eke kohomada karala thiyenne kiyana checklist eka.

## Step 1: Planning & Architecture
- [x] **Purpose:** Lightweight programming / general OS (50M CLI, 230M Desktop)
- [x] **Arch:** x86_64 (ARM64 0.3.0 plan)
- [x] **Desktop:** JWM + tint2 + picom + pcmanfm (XFCE nethuwa light)
- [ ] **Next:** 0.1.2 eke firmware decision (WiFi/GPU blobs include karanawada nadda)

**AI Prompt:**
> I want to build lightweight Linux distro for programming, 50MB CLI + 200MB desktop, x86_64, JWM. What components, DE, package manager should I choose? Compare BusyBox vs systemd.

## Step 2: Dev Environment
- [x] `scripts/deps.sh` — GCC, Make, Binutils, Bison, Flex, libssl-dev, `make check-env`
- [x] Ubuntu/Debian VM ready, `make deps` one command
- [x] CI: `.github/workflows/ci.yml` (check-env + busybox + rootfs-quick)

**AI Prompt:**
> Write bash script to detect Debian/Ubuntu/Fedora/Arch and install kernel build deps (gcc flex bison bc libssl-dev...). Add --check mode.

## Step 3: Kernel
- [x] `kernel.org v6.9` download + `kernel/novaos.config` (tinyconfig + CONFIG_SWAP/ZRAM/CGROUP)
- [x] `scripts/build-kernel.sh` — tinyconfig → apply config → olddefconfig → bzImage
- [x] `make menuconfig` guide in BUILDING.md

**AI Prompt:**
> Kernel compile error: <paste log>. Fix missing dependencies / driver issues for x86_64 ext4+virtio+fb+usb.

## Step 4: Rootfs
- [x] BusyBox 1_36_1 static (`busybox/novaos-busybox.config`) — `/bin /etc /home /usr`
- [x] `scripts/build-rootfs.sh` — mkdirs, BusyBox --install, overlay, perms 755
- [ ] Alt: `debootstrap` way docs (for Debian-base variant)

**AI Prompt:**
> Give me bash script to create minimal Linux rootfs dir structure and install BusyBox static. Handle CONFIG_PREFIX correctly.

## Step 5: Init + Package Manager
- [x] BusyBox init + `/etc/inittab` + `rcS/rcK` + `S01syslog S02network S03httpd S04firewall S06memory S10nova`
- [x] `nova-pkg` — control/files/postinstall, SHA256 verify, path-traversal block, DB in /var/lib/nova-pkg

**AI Prompt:**
> Write simple init system without systemd using BusyBox init + rcS. Add service S02network with udhcpc dhcp.

## Step 6: GUI
- [x] Xorg + JWM + tint2 + picom + feh + dmenu + pcmanfm + dillo (`desktop/packages.txt` ~180M)
- [x] `desktop/build-desktop.sh` — --check / overlay / --full (apt-get download + dpkg-deb -x)
- [x] `S05desktop`, `.xinitrc`, `nova-desktop` launcher, tint2rc
- [ ] **0.2.0:** Calamares → Wayland (labwc) experimental

**AI Prompt:**
> Integrate Xorg + JWM into minimal rootfs. Write .xinitrc, jwmrc, S05desktop service, handle --full vs overlay mode.

## Step 7: Branding
- [x] `/etc/os-release` (NovaOS 0.1.1 Aurora), `boot/grub.cfg` theme, wallpaper.png 2.2M
- [x] `nova-fetch` (neofetch-like), `nova-welcome` GTK/Python welcome app
- [x] Icons, tint2, skel

**AI Prompt:**
> Write Python GTK4 welcome app + control panel for custom OS. Show system info, network, package manager.

## Step 8: Installer + ISO
- [x] `nova-install sda` — fdisk + mkfs.ext4 + cp -a + grub-install (with YES-ERASE confirm)
- [x] `scripts/build-iso.sh` — xorriso El Torito + efi.img (grub-mkimage + mkfs.vfat + mtools) hybrid
- [x] `scripts/make-bootable-usb.sh` — findmnt root check, dry-run, double confirm
- [x] `scripts/verify-iso.sh` + `tools/verify-boot.sh` (BIOS+UEFI QEMU)

**AI Prompt:**
> Write bash to create hybrid BIOS/UEFI bootable ISO from kernel + initramfs + rootfs.squashfs. Detect isolinux/grub-mkrescue fallback.

---

## How AI Helped NovaOS (Best Prompts Used)
1. `Write bash script to automate debootstrap and create bootable Debian live image.` → build-rootfs.sh
2. `Kernel compile error <log> fix` → novaos.config
3. `How to integrate Calamares installer into custom distro?` → next 0.1.2 (see AI_PROMPT_PACK.md)
4. `Write Python GTK4 settings panel` → nova-welcome

## Next Release 0.1.2 TODO (from guide's "Practical" path)
- [ ] `make release` → out/release/ + SHA256SUMS + manifest.json
- [ ] `nova-update v2` --check/--latest (GitHub Releases OTA)
- [ ] Calamares config (see docs/CALAMARES_GUIDE.md)
- [ ] Bare-metal test matrix docs

> Tip: Beginners → don't do full LFS now. Use `desktop/build-desktop.sh --full` (Debian packages on top of tiny base) — same as guide's "Base Distro" method.
