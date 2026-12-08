#!/usr/bin/env bash
# build-kernel.sh - Compiles the Ariax kernel inside the chroot

set -e

# Ensure we are in the right place
if [ ! -f /usr/src/linux/.config ]; then
    echo "Error: No kernel source found in /usr/src/linux."
    echo "Please install the kernel sources first."
    exit 1
fi

cd /usr/src/linux

echo "Applying Ariax defconfig..."
cp /root/ariax_defconfig .config
make olddefconfig

echo "Compiling the kernel..."
# Use all available cores
make -j$(nproc)

echo "Installing the kernel and modules..."
make modules_install
make install

echo "Generating initramfs..."
# Assuming dracut is installed. If not, we'll need to add it.
dracut --force /boot/initramfs-ariax.img $(make kernelrelease)

echo "Kernel build complete."
echo "vmlinuz and initramfs are in /boot/"
