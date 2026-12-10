# AI Prompt Pack — Build OS From Scratch (NovaOS Edition)

> Copy-paste these prompts to ChatGPT / Claude to generate scripts for each of the 8 steps. Tuned for NovaOS (Busbox + tinyconfig).

### 1. Planning
```
I want to build lightweight Linux distro NovaOS 0.1.2: 50MB CLI, x86_64, JWM desktop, for programming. Suggest architecture, kernel base, init system, package manager, and GUI stack. Keep it <250MB.
```

### 2. Dev Env
```
Write scripts/deps.sh that detects Debian/Ubuntu/Fedora/Arch and installs: gcc make flex bison bc libssl-dev libelf-dev cpio qemu xorriso mtools dosfstools grub. Add --check mode that only prints missing deps without sudo.
```

### 3. Kernel
```
I use make tinyconfig then apply kernel/novaos.config via scripts/config. Kernel build fails with: <paste error>. Fix missing deps and add CONFIG needed for ext4, virtio-net, fbcon, USB, SWAP/ZRAM. Target x86_64 QEMU BIOS+UEFI.
```

### 4. Rootfs (BusyBox)
```
Write build-rootfs.sh that creates build/rootfs with /proc /sys /dev /run etc, builds BusyBox static via CONFIG_PREFIX=$(pwd)/build/rootfs, does BusyBox --install via symlink loop (not -s), handles --no-kernel-check, copies desktop/rootfs-overlay, fixes perms 755 for /etc/init.d/* and /usr/bin/nova-*. Dash-compatible (no brace expansion).
```

### 5. Init + Pkg
```
Write nova-pkg in sh: package is tar.gz with control + files/ + postinstall. Implement install/remove/list/info/build. Harden: reject .. path traversal, verify SHA256 if present, require NOVA_PKG_ALLOW_UNTRUSTED=1 otherwise, log to /var/log/nova-pkg.log. DB at /var/lib/nova-pkg.
```

### 6. GUI
```
Integrate JWM desktop into BusyBox rootfs. Use Debian packages xorg jwm tint2 picom feh pcmanfm etc (~180M). Write desktop/build-desktop.sh with 3 modes: --check (verify host deps), overlay (configs only 2M), --full (apt-get download + dpkg-deb -x into build/rootfs). Add S05desktop, .xinitrc, nova-desktop launcher with startx fallback.
```

### 7. Branding
```
Write Python GTK3 welcome app for NovaOS: shows logo (nova-fetch), system info, buttons [Terminal][Files][Install][Update], tips rotation from /usr/share/nova-desktop/tips.txt. Theme with wallpaper.png.
```

### 8. ISO + Installer
```
Write build-iso.sh that creates hybrid BIOS+UEFI ISO: detect isolinux.bin via 4-path search, create 4M FAT efi.img via grub-mkimage + mtools (fallback grub-mkrescue), use xorriso -b (isolinux) -e (efi.img) -isohybrid-gpt-basdat. Log HAS_ISOLINUX/HAS_EFI. Verify with verify-iso.sh (El Torito, kernel, initramfs).
Write make-bootable-usb.sh with safety: refuse if target is system drive (findmnt /), reject mounted partitions, check size>128G warn, require YES-ERASE-$DEV + ENTER double confirm, --dry-run mode.
```

### 9. Calamares (Next)
```
How to integrate Calamares graphical installer into custom minimal distro built from BusyBox? Provide calamares/modules/ config for partitioning (512M boot + root ext4), users, bootloader (grub). Target ISO live session with calamares launcher on desktop.
```

### 10. OTA Update
```
Extend nova-update to support GitHub Releases OTA: nova-update --check compares /etc/novaos-version vs manifest.json from https://github.com/.../releases/latest, --latest downloads tar.gz + SHA256SUMS, verifies, backs up /home, extracts over /, keeps rollback in /root/nova-backup. Add --list and offline file mode.
```

**Tip:** Paste full error log + file content when asking AI to fix. Example:
```
This script fails in dash with "brace expansion" error:
mkdir -p {proc,sys}
Fix it to be POSIX sh compatible.
```
