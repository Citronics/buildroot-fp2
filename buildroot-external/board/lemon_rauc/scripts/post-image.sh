#!/bin/sh
# Post-image of the Lemon RAUC image booted by U-Boot.
#
# Outputs in BINARIES_DIR:
#   sdcard.img - the A/B image, for "fastboot flash userdata"
#   update.raucb - a RAUC bundle of this build
#   u-boot-fp2.img - for "fastboot flash boot"
set -eu

BOARD_DIR="$(dirname "$0")/.."

# /boot of each slot: the kernel, its device tree and the initramfs.
# Under fakeroot, so that the files belong to root and not the build's user.
BOOT="$BINARIES_DIR/boot"
rm -rf "$BOOT"
mkdir -p "$BOOT"
cp "$BINARIES_DIR/zImage" "$BINARIES_DIR/initramfs.gz" \
	"$BINARIES_DIR/qcom-msm8974pro-fairphone-fp2.dtb" "$BOOT/"
for slot in A B; do
	rm -f "$BINARIES_DIR/boot-$slot.ext2"
	"$HOST_DIR/bin/fakeroot" -- sh -c '
		chown -R 0:0 "$1" &&
		"$2/sbin/mke2fs" -q -t ext2 -L "$3" -d "$1" "$4" 64M
	' mkboot "$BOOT" "$HOST_DIR" "boot-$slot" "$BINARIES_DIR/boot-$slot.ext2"
	cp "$BINARIES_DIR/rootfs.ext4" "$BINARIES_DIR/rootfs-$slot.ext4"
done

"$HOST_DIR/bin/mkimage" -A arm -O linux -T script -C none -n "RAUC A/B" \
	-d "$BOARD_DIR/boot.cmd" "$BINARIES_DIR/boot.scr" >/dev/null

support/scripts/genimage.sh -c "$BOARD_DIR/genimage.cfg"

"$BOARD_DIR/scripts/create-rauc-bundle.sh"

"$BOARD_DIR/../fairphone2/u-boot-image.sh"
