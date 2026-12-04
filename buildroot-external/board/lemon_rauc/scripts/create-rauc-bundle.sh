#!/bin/bash
# Script to create RAUC update bundle

set -e

BOARD_DIR="$(dirname $0)/.."
IMAGES_DIR="${BINARIES_DIR:-output/images}"
BUNDLE_DIR="${IMAGES_DIR}/rauc-bundle"

echo "=== Creating RAUC Update Bundle ==="

# Create bundle directory
rm -rf "${BUNDLE_DIR}"
rm -rf "${IMAGES_DIR}/update.raucb"
mkdir -p "${BUNDLE_DIR}"

# Both slots boot the same /boot image: boot.scr gives the kernel its slot
cp "${IMAGES_DIR}/boot-A.ext2" "${BUNDLE_DIR}/boot.img"

# Copy rootfs and boot images
echo "Copying rootfs image..."
cp "${IMAGES_DIR}/rootfs.ext4" "${BUNDLE_DIR}/rootfs.ext4"

# Create manifest
cat > "${BUNDLE_DIR}/manifest.raucm" << EOF
[update]
compatible=lemon-rauc-v1
version=$(date +%Y.%m.%d-%H%M%S)
description=Lemon RAUC Update Bundle

[bundle]
format=plain

[image.rootfs]
filename=rootfs.ext4

[image.boot]
filename=boot.img
EOF

# Sign and create bundle
CERT_PATH="${BOARD_DIR}/overlay/etc/rauc/ca.cert.pem"
KEY_PATH="${BOARD_DIR}/overlay/etc/rauc/ca.key.pem"

if [ -f "${CERT_PATH}" ] && [ -f "${KEY_PATH}" ]; then
    echo "Creating signed RAUC bundle..."
    rauc bundle \
        --cert="${CERT_PATH}" \
        --key="${KEY_PATH}" \
        "${BUNDLE_DIR}" \
        "${IMAGES_DIR}/update.raucb"

    echo "RAUC bundle created: ${IMAGES_DIR}/update.raucb"

    # Show bundle info (optional, ignore errors if keyring not available)
    echo ""
    echo "Bundle information:"
    rauc info --keyring="${CERT_PATH}" "${IMAGES_DIR}/update.raucb" 2>/dev/null || \
        echo "  Bundle: ${IMAGES_DIR}/update.raucb"
        echo "  (Run 'rauc info update.raucb' on target device for full details)"
else
    echo "ERROR: Certificate or key not found!"
    echo "Run scripts/generate-certs.sh first"
    exit 1
fi

echo "=== RAUC bundle creation complete ==="
