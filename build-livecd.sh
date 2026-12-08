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

# Assumes the kernel was built in the chroot and is available in /boot
sudo cp "$WORK_DIR/rootfs/boot/vmlinuz-ariax" "$WORK_DIR/rootfs/boot/vmlinuz-live"
sudo cp "$WORK_DIR/rootfs/boot/initramfs-ariax.img" "$WORK_DIR/rootfs/boot/initramfs-live.img"

sudo mkdir -p "$WORK_DIR/rootfs/boot/grub"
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
