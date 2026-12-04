#!/bin/sh
# U-Boot of the Fairphone 2 as the Android boot image the stock LK loads in
# place of a kernel: BINARIES_DIR/u-boot-fp2.img, for "fastboot flash boot".
# Run from a post-image script (BUILD_DIR, HOST_DIR and BINARIES_DIR set).
set -eu

uboot_dir=$(ls -d "$BUILD_DIR"/uboot-*/ | head -n1)
"$HOST_DIR/bin/python3" "$uboot_dir/citronics/mkbootimg.py" \
	--kernel "$BINARIES_DIR/u-boot.bin" \
	--output "$BINARIES_DIR/u-boot-fp2.img"
