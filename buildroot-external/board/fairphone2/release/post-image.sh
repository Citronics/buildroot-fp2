#!/bin/sh
# Post-image of the Fairphone 2 images booted by U-Boot: the /boot partition,
# the disk image, and U-Boot as the Android boot image the stock LK loads.
#
# usage: post-image.sh BINARIES_DIR lime|phone
#
# Outputs in BINARIES_DIR:
#   buildroot-lime-fp2.img or buildroot-fp2.img - the disk image, for
#       "fastboot flash userdata", a microSD card or a USB disk
#   u-boot-fp2.img - for "fastboot flash boot"
set -eu

FLAVOUR=${2:-phone}
case "$FLAVOUR" in
lime) IMAGE=buildroot-lime-fp2.img ;;
phone) IMAGE=buildroot-fp2.img ;;
*) echo "post-image.sh: unknown flavour $FLAVOUR (lime or phone)" >&2; exit 1 ;;
esac

. "$BINARIES_DIR/uuids.env"

BOOT="$BINARIES_DIR/boot"
cp "$BINARIES_DIR/zImage" "$BINARIES_DIR/initramfs.gz" "$BOOT/"
cp "$BINARIES_DIR"/qcom-msm8974pro-fairphone-fp2*.dtb "$BOOT/"
# A U-Boot older than the setup detection loads this name through fdtdir:
# the phone tree, which also boots the Limeboard (without its second USB-A
# port and with the phone's input voltage floor)
mkdir -p "$BOOT/qcom"
cp "$BOOT/qcom-msm8974pro-fairphone-fp2.dtb" "$BOOT/qcom/msm8974-fairphone-fp2.dtb"

rm -f "$BINARIES_DIR/boot.ext2"
# Under fakeroot, so that the files belong to root and not the build's user
"$HOST_DIR/bin/fakeroot" -- sh -c '
	chown -R 0:0 "$1" &&
	"$2/sbin/mke2fs" -q -t ext2 -L boot -U "$3" -d "$1" "$4" 128M
' mkboot "$BOOT" "$HOST_DIR" "$BOOT_UUID" "$BINARIES_DIR/boot.ext2"

# The root filesystem is made before the UUID the fstab and the kernel
# command line name can be given to it
"$HOST_DIR/sbin/e2fsck" -fy "$BINARIES_DIR/rootfs.ext4" >/dev/null || [ $? -le 1 ]
"$HOST_DIR/sbin/tune2fs" -U "$ROOT_UUID" -L root "$BINARIES_DIR/rootfs.ext4" >/dev/null

cfg="$BUILD_DIR/genimage-fp2.cfg"
sed "s/@IMAGE@/$IMAGE/" "$(dirname "$0")/genimage.cfg" > "$cfg"
support/scripts/genimage.sh -c "$cfg"

"$(dirname "$0")/../u-boot-image.sh"

echo "post-image.sh: $BINARIES_DIR/$IMAGE (root UUID $ROOT_UUID), $BINARIES_DIR/u-boot-fp2.img"
