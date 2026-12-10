# LUKS Full-Disk Encryption — Guide for NovaOS

> Kota 1 follow-up. NovaOS 0.1.1 installer uses plain ext4. For production/laptop, use LUKS.

## Option A: Manual (Recommended, 5 min)

Boot NovaOS live ISO (with `cryptsetup` — included if you did `make desktop-full`, else `apt install cryptsetup` on another live Linux):

```sh
# 1. Partition: 512M boot + rest LUKS
fdisk /dev/sda  # same as nova-install: p1 512M, p2 rest

# 2. Encrypt p2
cryptsetup luksFormat /dev/sda2   # set passphrase (min 12 chars)
cryptsetup open /dev/sda2 nova_root

# 3. Format
mkfs.ext4 /dev/sda1
mkfs.ext4 /dev/mapper/nova_root

# 4. Install NovaOS files (same as nova-install copy loop)
mount /dev/mapper/nova_root /mnt
mkdir -p /mnt/boot && mount /dev/sda1 /mnt/boot
for d in bin sbin etc lib lib64 usr var home root boot; do cp -a /$d /mnt/ 2>/dev/null; done
mkdir -p /mnt/proc /mnt/sys /mnt/dev

# 5. fstab (use UUID)
UUID_ROOT=$(blkid -s UUID -o value /dev/mapper/nova_root)
UUID_BOOT=$(blkid -s UUID -o value /dev/sda1)
cat > /mnt/etc/fstab <<EOF
UUID=$UUID_BOOT /boot ext4 defaults 0 2
UUID=$UUID_ROOT /     ext4 defaults 0 1
proc /proc proc defaults 0 0
EOF

# 6. crypttab + initramfs hook (if you use initramfs with cryptsetup)
echo "nova_root UUID=$(blkid -s UUID -o value /dev/sda2) none luks" > /mnt/etc/crypttab

# 7. GRUB — enable cryptodisk
grub-install --boot-directory=/mnt/boot /dev/sda
# Add to /mnt/boot/grub/grub.cfg: linux /vmlinuz root=/dev/mapper/nova_root cryptdevice=UUID=...:nova_root
```

## Option B: Future (0.2.0)
`nova-install --luks sda` will do above automatically (planned). Currently use Option A.

## Password Tips (Kota 1 strength)
- Min 12 chars for LUKS, 8 for user
- Not username, not `password/nova/root`
- Use `pwgen` or `nova-useradd <user> <strongpass>`

