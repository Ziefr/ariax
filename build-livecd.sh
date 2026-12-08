#!/usr/bin/env bash
# build-livecd.sh - Creates the Ariax LiveCD ISO from the stage3

set -e

STAGE3_TARBALL="${1:-/var/tmp/catalyst/builds/default/stage3-amd64-ariax-stage3-2026.tar.bz2}"
WORK_DIR="/tmp/ariax-livecd"
ISO_NAME="ariax-livecd-2026.iso"

if [ ! -f "$STAGE3_TARBALL" ]; then
    echo "Error: Stage3 tarball not found at $STAGE3_TARBALL"
    exit 1
fi

echo "Preparing LiveCD workspace..."
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR/rootfs"

echo "Extracting stage3..."
sudo tar -xpvf "$STAGE3_TARBALL" -C "$WORK_DIR/rootfs"

echo "Injecting Ariax installer and scripts..."
# Copy the installer and first-boot script into the LiveCD
sudo cp ariax-installer.sh "$WORK_DIR/rootfs/root/"
sudo cp first-boot.sh "$WORK_DIR/rootfs/root/"
sudo cp kernel/ariax_defconfig "$WORK_DIR/rootfs/root/"

# sudo cp "$WORK_DIR/rootfs/boot/vmlinuz-ariax" "$WORK_DIR/rootfs/boot/vmlinuz-live"
# sudo cp "$WORK_DIR/rootfs/boot/initramfs-ariax.img" "$WORK_DIR/rootfs/boot/initramfs-live.img"

echo "Configuring LiveCD boot environment..."
sudo mkdir -p "$WORK_DIR/rootfs/boot/grub"

cat << EOF | sudo tee "$WORK_DIR/rootfs/boot/grub/grub.cfg"
set default=0
set timeout=5

menuentry "Ariax LiveCD (Install)" {
    linux /boot/vmlinuz-live root=live:CDLABEL=ARIAX_LIVE rd.live.image quiet
    initrd /boot/initramfs-live.img
}
EOF

echo "Creating the ISO..."
if ! command -v xorriso &> /dev/null; then
    echo "Error: xorriso is not installed. Please install it."
    exit 1
fi

# Create the ISO (simplified version)
sudo xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "ARIAX_LIVE" \
    -eltorito-boot boot/grub/i386-pc/eltorito.img \
    -no-emul-boot \
    -boot-load-size 4 \
    -boot-info-table \
    -output "$ISO_NAME" \
    "$WORK_DIR/rootfs"

echo "LiveCD created: $ISO_NAME"
