#!/bin/sh
# Post-build of the Fairphone 2 images booted by U-Boot.
#
# usage: post-build.sh TARGET_DIR lime|phone
#
# The image is a disk with a /boot partition (ext2: kernel, device trees,
# initramfs, extlinux.conf) and the root (ext4), named by UUID on the kernel
# command line and in the fstab: the initramfs finds them on a USB disk, the
# microSD card or the eMMC (userdata), wherever the image was written. Each
# build gets new UUIDs, as the debos images do.
set -eu

TARGET_DIR=$1
FLAVOUR=${2:-phone}

# multipath-tools is here for the initramfs' kpartx, and the DHCP package's
# relay is not used: neither daemon runs
rm -f "$TARGET_DIR/etc/init.d/S60multipathd" "$TARGET_DIR/etc/init.d/S80dhcp-relay"

# S01fakeclock sets the clock to the build time until NTP has synchronised
date +%s > "$TARGET_DIR/etc/build-timestamp"

ROOT_UUID=$(cat /proc/sys/kernel/random/uuid)
BOOT_UUID=$(cat /proc/sys/kernel/random/uuid)
cat > "$BINARIES_DIR/uuids.env" <<EOF
ROOT_UUID=$ROOT_UUID
BOOT_UUID=$BOOT_UUID
EOF

# No boot-time check of /boot: on the eMMC it is a device-mapper partition
# of the image in userdata
cat > "$TARGET_DIR/etc/fstab" <<EOF
UUID=$ROOT_UUID	/		ext4	defaults	0 1
UUID=$BOOT_UUID	/boot		ext2	defaults	0 0
proc		/proc		proc	defaults	0 0
sysfs		/sys		sysfs	defaults	0 0
configfs	/sys/kernel/config	configfs	defaults	0 0
pstore		/sys/fs/pstore	pstore	defaults	0 0
devpts		/dev/pts	devpts	defaults,gid=5,mode=620	0 0
tmpfs		/dev/shm	tmpfs	mode=0777	0 0
tmpfs		/run		tmpfs	defaults,nosuid,nodev,mode=0755	0 0
tmpfs		/tmp		tmpfs	defaults,nosuid,nodev,mode=1777	0 0
EOF
mkdir -p "$TARGET_DIR/boot"

case "$FLAVOUR" in
lime|phone) ;;
*) echo "post-build.sh: unknown flavour $FLAVOUR (lime or phone)" >&2; exit 1 ;;
esac
root="rootfs=UUID=$ROOT_UUID bootpart=UUID=$BOOT_UUID resize_rootfs=1"
mkdir -p "$BINARIES_DIR/boot/extlinux"
# One entry for the phone and the Limeboard: U-Boot picks the phone or the
# Limeboard device tree at each boot and sets ${fdtfile} to it; fdtdir loads
# that file from /boot. The last console is /dev/console: the serial port,
# which the Limeboard always has.
cat > "$BINARIES_DIR/boot/extlinux/extlinux.conf" <<EOF
default Fairphone2
timeout 1
label Fairphone2
	kernel /zImage
	fdtdir /
	initrd /initramfs.gz
	append earlycon=msm_serial_dm,0xf991e000 console=tty1 console=ttyMSM0,115200 msm.vram=192m msm.allow_vram_carveout=1 fbcon=rotate:1 fbcon=font:TER16x32 $root
EOF
