# NovaOS userland (BusyBox)

NovaOS's userland is **BusyBox** (default `1_36_1` from
[mirror/busybox](https://github.com/mirror/busybox)), built **statically**
so the rootfs has no shared-library dependencies.

`novaos-busybox.config` is the full BusyBox configuration: static
linking, `ash` shell, `init` + `login`/`getty`, shadow passwords,
`udhcpc` DHCP, `httpd` web server, `mdev`, `syslogd`, `switch_root`
(for the initramfs), and the usual core utilities.

## Building

```sh
make busybox
# or: ./scripts/build-busybox.sh 1_36_1 $(nproc)
```

If `novaos-busybox.config` is missing, the build script falls back to
`make defconfig` + static linking.
