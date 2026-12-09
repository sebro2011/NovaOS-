# NovaOS Memory Management

## Kernel
* `CONFIG_SWAP=y`, `CONFIG_ZRAM=y` (lz4), `CONFIG_ZSMALLOC`, `CONFIG_LRU_GEN`, `CONFIG_TRANSPARENT_HUGEPAGE`, `CONFIG_CGROUP_MEMCG` (novaos.config)
* CFS scheduler + cgroups for memory isolation (future containers)

## Boot & Runtime
* **tmpfs** with size limits: `/run 64M`, `/dev/shm 128M`, `/tmp 256M` (fstab, noatime)
* **S06memory** service:
  * zram0 256M (compressed RAM, lz4, priority 100) — if kernel supports
  * /swapfile (create: `nova-mem swap-on`) — 512M file swap
  * /dev/sda3 partition swap (installer)
* **sysctl** (vm.swappiness=10, overcommit=1, dirty_ratio 15/5, vfs_cache_pressure 75, min_free 16M)

## Tools
```sh
nova-mem info      # free + meminfo + swap + sysctl
nova-mem swap-on   # create + enable /swapfile
nova-mem zram-on   # enable zram
free -h; cat /proc/meminfo; swapon --show
```

## Limits
* No swap by default (create manually for <1G RAM)
* No OOM killer tuning yet — next: earlyoom
* Desktop needs 1G RAM recommended (`make run MEM=1024`)

## Test
`make run MEM=256` → check `free` inside NovaOS; `make verify-boot` includes memory check
