#!/bin/sh
# Post-build of the Lemon RAUC image.
set -eu

BOARD_DIR="$(dirname "$0")/.."

if [ ! -f "$BOARD_DIR/overlay/etc/rauc/ca.cert.pem" ]; then
	"$BOARD_DIR/scripts/generate-certs.sh"
	cp "$BOARD_DIR/overlay/etc/rauc/ca.cert.pem" "$TARGET_DIR/etc/rauc/"
fi
# The signing key stays on the build host: a device needs only the certificate
rm -f "$TARGET_DIR/etc/rauc/ca.key.pem"

mkdir -p "$TARGET_DIR/boot" "$TARGET_DIR/mnt/bootstate" "$TARGET_DIR/mnt/data"

# S01fakeclock sets the clock from it until the network gives the time
date +%s > "$TARGET_DIR/etc/build-timestamp"
