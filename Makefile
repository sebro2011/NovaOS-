# NovaOS — build system
#
# Quick start:
#   make deps        # install host build dependencies (see scripts/deps.sh)
#   make all         # build kernel + busybox + rootfs + initramfs + ISO + disk image
#   make check-env   # verify host tools without building
#   make run         # boot the disk image in QEMU
#   make run-iso     # boot the ISO in QEMU
#   make test        # smoke-test the rootfs (no QEMU needed)
#   make help        # list all targets
#
# Configuration (override on the command line, e.g. `make all JOBS=8`):
#   KERNEL_VERSION   Linux kernel tag from torvalds/linux   (default: v6.9)
#   BUSYBOX_VERSION  BusyBox tag from mirror/busybox      (default: 1_36_1)
#   JOBS             parallel build jobs                  (default: nproc)
#   MEM              QEMU memory in MB                    (default: 512)

KERNEL_VERSION  ?= v6.9
BUSYBOX_VERSION ?= 1_36_1
JOBS            ?= $(shell nproc)
MEM             ?= 512

BUILD := build
OUT   := out
ROOTFS := $(BUILD)/rootfs
INITRAMFS := $(BUILD)/initramfs

KERNEL_SRC := $(BUILD)/linux-$(KERNEL_VERSION)
BUSYBOX_SRC := $(BUILD)/busybox-$(BUSYBOX_VERSION)

BZIMAGE := $(OUT)/bzImage
INITRD  := $(OUT)/initramfs.cpio.gz
IMAGE   := $(OUT)/novaos.img
ISO     := $(OUT)/novaos.iso

.PHONY: all kernel busybox rootfs rootfs-quick initramfs image iso run run-iso test verify-iso verify-boot check-env check clean distclean help deps desktop desktop-full desktop-check release firmware firmware-full

# --- Main target: clean build includes kernel --------------------------------
# Sequential to ensure kernel modules are present before rootfs is assembled.
# Fixes P0: clean repo first build now succeeds (was all: iso image with runtime checks only)
all:
	@echo "==> P0: Building NovaOS (kernel first)..."
	@$(MAKE) --no-print-directory check-env || { echo "ERROR: missing deps — run 'make deps'"; exit 1; }
	@$(MAKE) --no-print-directory kernel
	@$(MAKE) --no-print-directory busybox
	@$(MAKE) --no-print-directory rootfs
	@$(MAKE) --no-print-directory initramfs
	@$(MAKE) --no-print-directory image
	@$(MAKE) --no-print-directory iso
	@echo ""
	@echo "NovaOS build complete:"
	@echo "  Kernel : $(BZIMAGE) ($$(du -h $(BZIMAGE) 2>/dev/null | cut -f1 || echo 'missing'))"
	@echo "  Initrd : $(INITRD) ($$(du -h $(INITRD) 2>/dev/null | cut -f1 || echo 'missing'))"
	@echo "  Image  : $(IMAGE) ($$(du -h $(IMAGE) 2>/dev/null | cut -f1 || echo 'missing'))"
	@echo "  ISO    : $(ISO) ($$(du -h $(ISO) 2>/dev/null | cut -f1 || echo 'missing'))"
	@echo ""
	@echo "Verify:  make verify-iso && make check"
	@echo "Try it:  make run        (disk image in QEMU)"
	@echo "         make run-iso     (ISO in QEMU)"

check-env:
	./scripts/check-env.sh

# Alias for CI
check: test verify-iso
	@echo "All checks passed (use 'make verify-boot' for QEMU boot test if QEMU+OVMF available)"

deps:
	./scripts/deps.sh

kernel: $(BZIMAGE)

$(BZIMAGE):
	./scripts/build-kernel.sh "$(KERNEL_VERSION)" "$(JOBS)"

busybox: $(BUSYBOX_SRC)/busybox

$(BUSYBOX_SRC)/busybox:
	./scripts/build-busybox.sh "$(BUSYBOX_VERSION)" "$(JOBS)"

# Full rootfs (with kernel modules if kernel was built) — used by `all`
rootfs: busybox
	./scripts/build-rootfs.sh

# Quick rootfs without kernel — for sandbox/test where flex/bison missing
rootfs-quick: busybox
	./scripts/build-rootfs.sh --no-kernel-check

initramfs: busybox
	./scripts/build-initramfs.sh

# image/iso now have proper Make prerequisites (not just runtime checks)
# P0 fix: kernel is explicit prerequisite so clean build works
image: $(BZIMAGE) rootfs initramfs
	./scripts/build-image.sh

iso: $(BZIMAGE) rootfs initramfs
	./scripts/build-iso.sh

run: image
	./scripts/run-qemu.sh "$(MEM)"

run-iso: iso
	./scripts/run-qemu-iso.sh "$(MEM)"

test: rootfs
	./tools/test-rootfs.sh

# P1: Verify ISO bootability (no QEMU boot needed, just structure)
verify-iso: iso
	./scripts/verify-iso.sh "$(ISO)"

# P1+P2: Boot verification via QEMU (BIOS + UEFI if OVMF present)
verify-boot: iso image
	./scripts/verify-boot.sh

clean:
	./scripts/clean.sh

distclean: clean
	rm -rf out build
	@echo "Distclean done."

# P4: NOVA Desktop — optional graphical overlay (P4.1: overlay or --full bundle)
desktop: rootfs
	./desktop/build-desktop.sh
desktop-full: rootfs
	./desktop/build-desktop.sh --full
desktop-check:
	./desktop/build-desktop.sh --check

firmware:
	./scripts/fetch-firmware.sh
firmware-full:
	./scripts/fetch-firmware.sh --all

release:
	./scripts/make-release.sh

help:
	@echo "NovaOS targets:"
	@echo "  make all        build everything (kernel + ISO + disk image) — use for clean build"
	@echo "  make check-env  verify host build dependencies"
	@echo "  make check      run test + verify-iso"
	@echo "  make kernel     build Linux kernel (bzImage)"
	@echo "  make busybox    build BusyBox userland"
	@echo "  make rootfs     assemble the root filesystem (with kernel modules if present)"
	@echo "  make rootfs-quick  assemble rootfs without kernel (for test/sandbox)"
	@echo "  make initramfs  build the initramfs image"
	@echo "  make image      build bootable disk image ($(IMAGE))"
	@echo "  make iso        build bootable ISO ($(ISO))"
	@echo "  make verify-iso verify ISO boot structure (no QEMU needed)"
	@echo "  make verify-boot verify ISO boot via QEMU (BIOS+UEFI)"
	@echo "  make desktop    build NOVA Desktop overlay (configs, 2M)"
	@echo "  make desktop-full build NOVA Desktop full X bundle (~180M)"
	@echo "  make desktop-check verify desktop host deps"
	@echo "  make run        boot disk image in QEMU"
	@echo "  make run-iso    boot ISO in QEMU"
	@echo "  make test       smoke-test rootfs with chroot (no QEMU needed)"
	@echo "  make deps       install host build dependencies"
	@echo "  make clean      remove build/ and out/"
	@echo "  make distclean  remove all generated files"
