# NovaOS — build system
#
# Quick start:
#   make deps        # install host build dependencies (see scripts/deps.sh)
#   make all         # build kernel + busybox + rootfs + initramfs + ISO + disk image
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

.PHONY: all kernel busybox rootfs initramfs image iso run run-iso test clean help deps

all: iso image
	@echo ""
	@echo "NovaOS build complete:"
	@echo "  Kernel : $(BZIMAGE)"
	@echo "  Initrd : $(INITRD)"
	@echo "  Image  : $(IMAGE)"
	@echo "  ISO    : $(ISO)"
	@echo ""
	@echo "Try it:  make run        (disk image in QEMU)"
	@echo "         make run-iso     (ISO in QEMU)"

deps:
	./scripts/deps.sh

kernel: $(BZIMAGE)

$(BZIMAGE):
	./scripts/build-kernel.sh "$(KERNEL_VERSION)" "$(JOBS)"

busybox: $(BUSYBOX_SRC)/busybox

$(BUSYBOX_SRC)/busybox:
	./scripts/build-busybox.sh "$(BUSYBOX_VERSION)" "$(JOBS)"

rootfs: busybox
	./scripts/build-rootfs.sh

initramfs: busybox
	./scripts/build-initramfs.sh

image: rootfs initramfs
	@if [ ! -f "$(BZIMAGE)" ]; then echo "Kernel missing — run 'make kernel' first (see docs/BUILDING.md)."; exit 1; fi
	./scripts/build-image.sh

iso: rootfs initramfs
	@if [ ! -f "$(BZIMAGE)" ]; then echo "Kernel missing — run 'make kernel' first (see docs/BUILDING.md)."; exit 1; fi
	./scripts/build-iso.sh

run: image
	./scripts/run-qemu.sh "$(MEM)"

run-iso: iso
	./scripts/run-qemu-iso.sh "$(MEM)"

test: rootfs
	./tools/test-rootfs.sh

clean:
	./scripts/clean.sh

help:
	@echo "NovaOS targets:"
	@echo "  make all        build everything (ISO + disk image)"
	@echo "  make kernel     build Linux kernel (bzImage)"
	@echo "  make busybox    build BusyBox userland"
	@echo "  make rootfs     assemble the root filesystem"
	@echo "  make initramfs  build the initramfs image"
	@echo "  make image      build bootable disk image ($(IMAGE))"
	@echo "  make iso        build bootable ISO ($(ISO))"
	@echo "  make run        boot disk image in QEMU"
	@echo "  make run-iso    boot ISO in QEMU"
	@echo "  make test       smoke-test rootfs with chroot (no QEMU needed)"
	@echo "  make deps       install host build dependencies"
	@echo "  make clean      remove build/ and out/"
