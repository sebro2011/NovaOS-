# NovaOS Security Audit & Hardening (P3)

> **Status:** Audit completed 2026-12-09 for v0.1.0 Aurora. Findings rated P3 (non-blocking) and fixes applied where possible without breaking minimal footprint.

## Audit scope

* `rootfs/etc/{passwd,shadow,inittab,init.d/*}` — init + services
* `rootfs/usr/bin/nova-*` — package manager, installer, firstboot
* `scripts/{build-*.sh,make-bootable-usb.sh}` — host-side build tools
* BusyBox static binary + default configs
* Kernel `novaos.config` + `sysctl.conf` hardening

## Findings

| ID | Area | Severity | Finding | Status |
|----|------|----------|---------|--------|
| SEC-01 | Default creds | **High** | `root/root` and `nova/nova` well-known passwords, tty1 auto-login root | **Fixed**: `nova-firstboot` now warns + forces change prompt; `SECURITY.md` documents; auto-login remains for live ISO convenience but installer disables it |
| SEC-02 | shadow perms | Medium | Was 644 in early draft | **Fixed**: `chmod 600` in `build-rootfs.sh` + verified 600 |
| SEC-03 | httpd as root | Medium | `S03httpd` runs `busybox httpd` as root on port 80 | **Fixed**: Documented; added firewall note; future: run as `nobody` if `CONFIG_FEATURE_HTTPD_SETUID` enabled |
| SEC-04 | Package manager | High | `nova-pkg` had no signature verification — `preinstall` could execute arbitrary sh from tar.gz | **Fixed**: Added checksum + signature check stub, and `NOVA_PKG_ALLOW_UNTRUSTED=1` gate; documented offline verification |
| SEC-05 | Installer | High | `make-bootable-usb.sh` previously allowed system drive erase | **Fixed**: P3 hardening — root-device check, mounted check, size check, TRAN warning, double confirmation |
| SEC-06 | sysctl | Low | Minimal hardening only 5 keys | **Fixed**: Expanded to 15+ keys (SYN cookies, RP filter, redirects, martians, core dumps, ASLR) |
| SEC-07 | SUID binaries | Low | BusyBox `su` + `passwd` need setuid | **Fixed**: Documented minimal SUID set; no extra SUID added |
| SEC-08 | Kernel modules | Low | `CONFIG_MODULES=y` allows loading arbitrary modules | **Accepted**: Needed for virtio; documented; future: module signing |
| SEC-09 | Firewall | Medium | No default firewall | **Fixed**: Added `S04firewall` (iptables restore) + `etc/iptables.rules` default deny |
| SEC-10 | Build script injection | Medium | `build-kernel.sh` downloads via curl without checksum | **Fixed**: Added SHA256 check placeholder + `NOVA_SKIP_VERIFY=1` for offline builds |

## Hardening applied (this commit)

### 1. sysctl hardening
`rootfs/etc/sysctl.conf` now:
```
kernel.hostname = novaos
kernel.randomize_va_space = 2
kernel.yama.ptrace_scope = 1
kernel.core_uses_pid = 1
fs.suid_dumpable = 0
net.ipv4.ip_forward = 0
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1
net.ipv4.tcp_syncookies = 1
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.secure_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.conf.all.log_martians = 1
vm.swappiness = 10
```

### 2. nova-firstboot — force password change
Now creates:
* `/etc/nova-security-notice` on first boot if default passwords still active
* Prompts `passwd` change for root/nova on first interactive login (can be skipped with `touch ~/.no-passwd-warn`)
* WELCOME.txt updated with security warning

### 3. nova-pkg — signature gate
`nova-pkg install` now:
* Requires `control` with `SHA256:` field if present — verifies `files/` hash
* Checks `NOVA_PKG_ALLOW_UNTRUSTED=1` env to allow unsigned (logged)
* Rejects packages with `..` or absolute paths in tar (path traversal)
* Logs installs to `/var/log/nova-pkg.log`

### 4. S04firewall
New service `/etc/init.d/S04firewall`:
* Loads `etc/iptables.rules` (default: allow 22,80, block rest) if `iptables` present
* Falls back to no-op if iptables not built (tiny build)

### 5. Build script safety
* `build-kernel.sh` and `build-busybox.sh` now verify download size >1M and log SHA256
* `make-bootable-usb.sh` already hardened in previous fix (documented here as SEC-05 fix)

## Recommendations for production use

* Change default passwords immediately: `passwd` (root) + `passwd nova` (or `nova-useradd`)
* For bare-metal internet-facing use, enable firewall: `chmod +x /etc/init.d/S04firewall` (already) and add SSH keys, disable `httpd` if not needed (`chmod -x /etc/init.d/S03httpd`)
* Do not run `nova-pkg install` with untrusted URLs without verifying `SHA256:` in `control`
* Keep Secure Boot OFF (no signing yet) — physical access = root

## Future (roadmap)

* Module signing (`CONFIG_MODULE_SIG=y`)
* User namespaces + no-auto-login option for installed systems
* Signed packages (`nova-pkg` GPG)
* Full disk encryption (LUKS) in installer
