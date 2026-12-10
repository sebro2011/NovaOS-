# NOVA Desktop — Lightweight Graphical Environment for NovaOS (P4)

> **Status:** Kota 4 complete (0.2.0-beta). Overlay 2.3M + full ~300M with X + Calamares. CLI remains default; desktop optional.

## Vision

NOVA Desktop is a fast, minimal desktop for NovaOS that:

* Boots in <3s on QEMU (512M RAM)
* Uses <150M RAM idle (Xorg + JWM + panel)
* Feels like a modern Linux desktop (wallpaper, panel, app menu, file manager, terminal)
* Stays true to NovaOS: no systemd, no heavy GNOME/KDE deps, BusyBox-friendly

## Architecture

```
┌─────────────────────────────────────────┐
│  Apps: Terminal (xterm/st), Browser (dillo/links2), File Manager (pcmanfm) │
│  Panel: tint2 / jwm tray + nova-panel   │
├─────────────────────────────────────────┤
│  WM: JWM (Joe's Window Manager) ~2M, or Fluxbox fallback                    │
│  Display: Xorg (xserver-xorg) + libinput / fbdev                            │
├─────────────────────────────────────────┤
│  Session: nova-desktop (xinit) → .xinitrc → JWM → panel → apps             │
│  Login: S05desktop (optional auto-start on tty1 if desktop installed)       │
└─────────────────────────────────────────┘
```

**Why JWM?**
* No systemd, no dbus required (fits NovaOS)
* Single config `system.jwmrc` (XML, easy to theme)
* Built-in tray/panel, no extra panel needed if desired
* Fallbacks: `fluxbox` or `openbox` if JWM not available

## Quick Start

### On a desktop-capable host (Debian/Ubuntu)
```sh
# 1. Build base NovaOS first
make all

# 2. Build desktop overlay (adds Xorg + JWM to rootfs)
make desktop
# -> adds /etc/X11/xorg.conf, /home/nova/.xinitrc, /usr/bin/nova-desktop, wallpaper

# 3. Rebuild ISO with desktop
make iso
make verify-iso
make run-iso  # should show text login; run `nova-desktop` to start GUI
```

### Manual install on running NovaOS (if X packages available)
```sh
nova-pkg install nova-desktop-0.1.0.tar.gz
nova-desktop   # start from tty1
```

## Components

| File | Purpose |
|------|---------|
| `rootfs-overlay/etc/X11/xorg.conf` | Minimal X config (fbdev + input) |
| `rootfs-overlay/home/nova/.xinitrc` | Starts nova-desktop session |
| `rootfs-overlay/usr/bin/nova-desktop` | Session launcher (handles X + JWM) |
| `rootfs-overlay/etc/jwm/system.jwmrc` | Window manager config (theme, menu, tray) |
| `rootfs-overlay/etc/init.d/S05desktop` | Auto-start desktop on tty1 if `desktop` flag exists |
| `rootfs-overlay/usr/share/nova-desktop/wallpaper.png` | Default wallpaper (deep space nova) |
| `build-desktop.sh` | Host script: installs X deps into rootfs overlay |

## Controls

* **Panel:** Bottom tray with Start → Terminal, Files, Browser, Settings, Logout
* **Keys:** `Alt+Tab` switch, `Alt+F4` close, `Alt+F2` run (`dmenu` if present)
* **Logout:** Menu → Logout or `pkil` via panel

## Roadmap (Kota 4 — 0.2.0)

* [x] P4.0 — Design doc + JWM config + nova-desktop launcher + wallpaper
* [x] P4.1 — Packages Xorg + JWM + bundle (make desktop-full via apt-get download + dpkg-deb -x)
* [x] P4.2 — File manager + terminal + browser (pcmanfm, dillo, lxterminal)
* [x] Kota4 — Calamares graphic installer + branding (settings.conf, partition/users modules, postinstall hook)
* [x] Kota4 — LightDM optional (lightdm.conf + S06lightdm, autologin disabled)
* [ ] P4.4 — Wayland (labwc) experimental (0.4.0)

**Kota 4 quick:** `make desktop` (2M overlay, calamares config) / `make desktop-full` (~300M with X + calamares) -> `make iso` -> live: `calamares` or `Install NovaOS` icon.
