# Calamares — Graphic Installer for NovaOS (0.1.2 Plan)

> Guide eke Step 8 "Installer" eke Modern Graphic Installer eka thama Calamares. NovaOS eke dan `nova-install sda` (CLI) thiyenawa — eka Calamares walata hadana widiya.

## Why?
- `nova-install` requires typing `sda` + double confirm — good but CLI.
- Calamares = Ubuntu/Arch wala dekina GUI installer (partition slider, user create, slideshow).

## Option A: Keep Minimal (Current, 0.1.1)
- Live ISO boot → `nova-install` or `sudo nova-install sda`
- Doc: `docs/PC-BOOT-GUIDE.md`, `docs/INSTALLING.md`

## Option B: Add Calamares (0.1.2, needs --full)

### 1. Build dependency
```sh
make desktop-full   # X + JWM + full Debian stack already (~180M)
sudo apt install calamares calamares-settings-debian
```

### 2. Minimal config
```
desktop/rootfs-overlay/etc/calamares/settings.conf
desktop/rootfs-overlay/etc/calamares/modules/partition.conf  # 512M /boot + / ext4 (same as nova-install)
desktop/rootfs-overlay/etc/calamares/modules/users.conf
desktop/rootfs-overlay/etc/calamares/branding/novaos/ # slideshow + wallpaper
```

`partition.conf` eke NovaOS layout eka copy karanna:
- `o\nn\np\n1\n\n+512M\nn\np\n2\n\n\nw\n` → Calamares eke `requiredPartitionTable: gpt` + `efiSystemPartition: 512M`

### 3. Live ISO integration
- `desktop/build-desktop.sh --full` eke `calamares` package add → `desktop/packages.txt`
- `.desktop` launcher: `/usr/share/applications/calamares.desktop` (Install NovaOS)
- JWM menu + desktop icon auto appear

### 4. Post-install hook
Calamares `shellprocess` module eken `nova-install` logic reuse:
- copy `/` → target (except /proc /sys /dev)
- write `/etc/fstab` (same template)
- `grub-install` + `grub-mkconfig`

## Practical Recommendation
- **Beginners:** Use `live-build` (Debian base) + Calamares — 1 week.
- **NovaOS (custom base):** Keep `nova-install` for 0.1.x, add Calamares only in `--full` ISO (not overlay). Keeps CLI ISO 50M.

## AI Prompt to Generate Config
```
Generate calamares settings.conf + partition.conf for custom distro: 512M boot ext4 + rest root ext4, grub bios+uefi, user creation, copy live system via rsync. Branding NovaOS Aurora.
```

## Test
```sh
make iso          # with calamares in packages.txt
make run-iso      # QEMU → desktop → click Install NovaOS
make verify-iso   # check El Torito still ok
```
