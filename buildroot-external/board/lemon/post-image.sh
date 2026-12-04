#!/bin/sh
# Post-image of the Lemon image booted by U-Boot.
#
# Outputs in BINARIES_DIR:
#   sdcard.img - for "fastboot flash userdata"
#   u-boot-fp2.img - for "fastboot flash boot"
set -eu

BOARD_DIR=$(dirname "$0")
BOOT="$BINARIES_DIR/boot"

rm -rf "$BOOT" "$BINARIES_DIR/boot.ext2"
mkdir -p "$BOOT/extlinux"
cp "$BINARIES_DIR/zImage" "$BINARIES_DIR/initramfs.gz" \
	"$BINARIES_DIR/qcom-msm8974pro-fairphone-fp2.dtb" "$BOOT/"
cp "$BOARD_DIR/extlinux/extlinux.conf" "$BOOT/extlinux/"

# Under fakeroot, so that the files belong to root and not the build's user
"$HOST_DIR/bin/fakeroot" -- sh -c '
	chown -R 0:0 "$1" &&
	"$2/sbin/mke2fs" -q -t ext2 -L boot -d "$1" "$3" 64M
' mkboot "$BOOT" "$HOST_DIR" "$BINARIES_DIR/boot.ext2"

support/scripts/genimage.sh -c "$BOARD_DIR/genimage.cfg"

"$BOARD_DIR/../fairphone2/u-boot-image.sh"
