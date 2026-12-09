#!/bin/sh
# test-rootfs.sh — smoke-test the assembled NovaOS rootfs using chroot.
# No QEMU or kernel needed: runs the real BusyBox + init scripts against
# the host kernel. Run via `make test` (needs root for chroot).
set -e
cd "$(dirname "$0")/.."

ROOTFS=build/rootfs
[ -d "$ROOTFS" ] || { echo "Rootfs missing — run 'make rootfs' first."; exit 1; }

if [ "$(id -u)" != "0" ]; then
    echo "test-rootfs.sh needs root (chroot). Re-running with sudo..."
    exec sudo "$0" "$@"
fi

PASS=0; FAIL=0
ok()   { PASS=$((PASS+1)); echo "  PASS  $1"; }
bad()  { FAIL=$((FAIL+1)); echo "  FAIL  $1"; }
run_in_rootfs() { chroot "$ROOTFS" /bin/sh -c "$1" >/dev/null 2>&1; }

echo "NovaOS rootfs smoke tests ($ROOTFS)"
echo "-----------------------------------"

run_in_rootfs 'true' && ok "chroot shell works" || bad "chroot shell works"

run_in_rootfs 'busybox | grep -q BusyBox' && ok "BusyBox runs" || bad "BusyBox runs"

run_in_rootfs '[ -x /sbin/init ]' && ok "PID 1 init present (/sbin/init)" || bad "PID 1 init present"

run_in_rootfs '[ -f /etc/inittab ] && grep -q sysinit /etc/inittab' && ok "inittab defines sysinit" || bad "inittab defines sysinit"

run_in_rootfs '[ -x /etc/init.d/rcS ] && sh -n /etc/init.d/rcS' && ok "rcS syntax OK" || bad "rcS syntax OK"

run_in_rootfs '[ -x /etc/init.d/rcK ] && sh -n /etc/init.d/rcK' && ok "rcK syntax OK" || bad "rcK syntax OK"

for s in /etc/init.d/S*; do
    run_in_rootfs "sh -n $s" && ok "service $s syntax OK" || bad "service $s syntax OK"
done

run_in_rootfs 'sh -n /usr/bin/nova-fetch && /usr/bin/nova-fetch >/dev/null' \
    && ok "nova-fetch runs" || bad "nova-fetch runs"

run_in_rootfs 'sh -n /usr/bin/nova-pkg && /usr/bin/nova-pkg list >/dev/null' \
    && ok "nova-pkg runs" || bad "nova-pkg runs"

run_in_rootfs 'sh -n /usr/bin/nova-firstboot && /usr/bin/nova-firstboot' \
    && ok "nova-firstboot runs" || bad "nova-firstboot runs"

run_in_rootfs 'sh -n /usr/bin/nova-install && sh -n /usr/bin/nova-update && sh -n /usr/bin/nova-useradd' \
    && ok "nova-install/update/useradd syntax OK" || bad "nova tools syntax OK"

run_in_rootfs '[ -f /etc/os-release ] && grep -q NovaOS /etc/os-release' \
    && ok "os-release identifies NovaOS" || bad "os-release identifies NovaOS"

run_in_rootfs '[ -f /etc/passwd ] && grep -q "^root:" /etc/passwd && grep -q "^nova:" /etc/passwd' \
    && ok "root + nova users defined" || bad "root + nova users defined"

run_in_rootfs '[ -f /etc/shadow ] && [ "$(stat -c %a /etc/shadow)" = "600" ]' \
    && ok "/etc/shadow permissions 600" || bad "/etc/shadow permissions 600"

run_in_rootfs 'ls /bin/sh /bin/ls /bin/cat >/dev/null' && ok "core applets linked" || bad "core applets linked"

run_in_rootfs 'udhcpc -h 2>&1 | head -1 | grep -qi udhcpc' && ok "udhcpc (DHCP) available" || bad "udhcpc available"

run_in_rootfs 'httpd -h 2>&1 | head -1 | grep -qi httpd' && ok "httpd available" || bad "httpd available"

run_in_rootfs '[ -f /usr/share/www/index.html ]' && ok "web docroot present" || bad "web docroot present"

echo "-----------------------------------"
echo "Result: $PASS passed, $FAIL failed"
[ "$FAIL" = "0" ] && echo "All rootfs tests passed." || { echo "Some tests FAILED."; exit 1; }
