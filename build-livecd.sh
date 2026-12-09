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

if ! command -v xorriso &> /dev/null; then
    echo "Error: xorriso is required to build the ISO."
    exit 1
fi

echo "Extracting stage3..."
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR/rootfs"
sudo tar -xpvf "$STAGE3_TARBALL" -C "$WORK_DIR/rootfs"

echo "Copying installer files..."
sudo cp ariax-installer.sh first-boot.sh "$WORK_DIR/rootfs/root/"
sudo cp kernel/ariax_defconfig "$WORK_DIR/rootfs/root/"

echo "Copying kernel from stage3-root..."
sudo cp ./stage3-root/boot/vmlinuz-ariax "$WORK_DIR/rootfs/boot/vmlinuz-live"
sudo cp ./stage3-root/boot/initramfs-ariax.img "$WORK_DIR/rootfs/boot/initramfs-live.img"

echo "Setting up GRUB for BIOS boot..."
# Ensure the eltorito image exists
sudo mkdir -p "$WORK_DIR/rootfs/boot/grub/i386-pc"
if [ -f /usr/lib/grub/i386-pc/eltorito.img ]; then
    sudo cp /usr/lib/grub/i386-pc/eltorito.img "$WORK_DIR/rootfs/boot/grub/i386-pc/"
elif [ -f /usr/lib/grub/i386-pc/boot_hybrid.img ]; then
    sudo cp /usr/lib/grub/i386-pc/boot_hybrid.img "$WORK_DIR/rootfs/boot/grub/i386-pc/eltorito.img"
elif [ -f /usr/lib/grub/i386-pc/cdboot.img ]; then
    sudo cp /usr/lib/grub/i386-pc/cdboot.img "$WORK_DIR/rootfs/boot/grub/i386-pc/eltorito.img"
else
    echo "Error: Could not find GRUB boot image files in /usr/lib/grub/i386-pc/"
    exit 1
fi

# Copy the rest of the grub modules
sudo cp -r /usr/lib/grub/i386-pc/* "$WORK_DIR/rootfs/boot/grub/i386-pc/"

# Create the grub.cfg
sudo tee "$WORK_DIR/rootfs/boot/grub/grub.cfg" > /dev/null << 'EOF'
set default=0
set timeout=5

menuentry "Ariax LiveCD" {
    linux /boot/vmlinuz-live root=live:CDLABEL=ARIAX_LIVE rd.live.image quiet
    initrd /boot/initramfs-live.img
}
EOF

echo "Building ISO..."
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
