# NovaOS Update System (Kota 2 — OTA)

## For Users (inside NovaOS)

```sh
su
nova-update --check   # local v0.1.1 vs GitHub latest v0.1.2?
nova-update --list    # recent releases
nova-update --latest  # download + SHA verify + install
reboot

# Or manual:
nova-update https://github.com/sebro2011/NovaOS-/releases/download/v0.1.2/novaos-rootfs-0.1.2.tar.gz
nova-update /tmp/my.tar.gz  # offline file
nova-update --rollback      # info to revert
```

Preserves `/home` + `/etc/hostname`, saves prev version in `/root/nova-backup/prev-version.txt`.

Env: `NOVA_REPO=owner/repo`, `NOVA_SKIP_VERIFY=1` (skip SHA), `NOVA_MANIFEST_URL=https://.../manifest.json`

## For Maintainers (host, create release)

```sh
make all                  # build kernel + rootfs + iso
make release              # out/release/v0.1.2/ -> tar.gz + SHA256SUMS + manifest.json
gh release create v0.1.2 out/release/v0.1.2/* --title "NovaOS 0.1.2" --notes "Kota 2 OTA"
```

`manifest.json` contains version/tag/repo/files/sha256 — used by `nova-update --check`.

## Security

- Downloads verify via `.sha256` or `SHA256SUMS` if published. If missing, warns; set `NOVA_SKIP_VERIFY=1` to allow offline.
- Rollback: previous version string kept; re-download old release to restore.

