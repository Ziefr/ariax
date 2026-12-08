#!/usr/bin/env bash
# ariax-installer.sh - Basic installer for Ariax Linux
# This script is meant to be run from the Ariax LiveCD.
# It is intentionally simple: no GUI, just prompts.

set -e

echo "Welcome to the Ariax Installer."
echo "This script will guide you through a basic installation."
echo "Warning: This will erase the target disk."
echo

# 1. Select target disk
lsblk
echo
read -p "Enter the target disk (e.g., /dev/sda or /dev/nvme0n1): " DISK

if [ ! -b "$DISK" ]; then
    echo "Error: $DISK is not a block device."
    exit 1
fi

read -p "Are you sure you want to erase $DISK? [y/N] " CONFIRM
if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo "Aborting."
    exit 1
fi

# 2. Partitioning
echo "Partitioning $DISK..."
# For simplicity, we assume UEFI and create a 512MB EFI partition and the rest for root.
parted -s "$DISK" mklabel gpt
parted -s "$DISK" mkpart primary fat32 1MiB 513MiB
parted -s "$DISK" set 1 esp on
parted -s "$DISK" mkpart primary ext4 513MiB 100%

# Determine partition names (handles /dev/sda1 vs /dev/nvme0n1p1)
if [[ "$DISK" == *"nvme"* ]]; then
    EFI_PART="${DISK}p1"
    ROOT_PART="${DISK}p2"
else
    EFI_PART="${DISK}1"
    ROOT_PART="${DISK}2"
fi

# 3. Formatting
echo "Formatting partitions..."
mkfs.fat -F32 "$EFI_PART"
mkfs.ext4 "$ROOT_PART"

# 4. Mounting
echo "Mounting filesystems..."
mount "$ROOT_PART" /mnt
mkdir -p /mnt/boot
mount "$EFI_PART" /mnt/boot

# 5. Extracting the base system
STAGE3_TARBALL="/root/ariax-stage3-latest.tar.bz2"
if [ ! -f "$STAGE3_TARBALL" ]; then
    echo "Error: Stage3 tarball not found at $STAGE3_TARBALL"
    exit 1
fi

echo "Extracting base system..."
tar -xpvf "$STAGE3_TARBALL" -C /mnt

# 6. Basic configuration
echo "Configuring the system..."
genfstab -U /mnt >> /mnt/etc/fstab
cp /etc/resolv.conf /mnt/etc/resolv.conf

# Set root password
echo "Set the root password:"
chroot /mnt passwd

# 7. Desktop Environment Selection
echo
echo "Select a Desktop Environment or Window Manager:"
echo "1) KDE Plasma (Full desktop, ~1.5GB RAM)"
echo "2) Xfce (Lightweight, ~400MB RAM)"
echo "3) LXQt (Ultra-lightweight, ~250MB RAM)"
echo "4) Niri (Scrollable tiling Wayland compositor, ~150MB RAM)"
echo "5) SwayFX (Tiling Wayland compositor with eye-candy, ~200MB RAM)"
echo "6) Terminal only (No GUI, for advanced users)"
read -p "Enter your choice [1-6]: " DE_CHOICE

DE_PACKAGE=""
case $DE_CHOICE in
    1) DE_PACKAGE="desktop-kde" ;;
    2) DE_PACKAGE="desktop-xfce" ;;
    3) DE_PACKAGE="desktop-lxqt" ;;
    4) DE_PACKAGE="desktop-niri" ;;
    5) DE_PACKAGE="desktop-swayfx" ;;
    6) DE_PACKAGE="" ;;
    *) echo "Invalid choice. Aborting."; exit 1 ;;
esac

# 8. Network configuration
echo "Configuring network..."
# We assume NetworkManager is installed in the base system
chroot /mnt systemctl enable NetworkManager 2>/dev/null || chroot /mnt rc-update add NetworkManager default

# 9. Install Desktop Environment (if selected)
if [ -n "$DE_PACKAGE" ]; then
    echo "Installing $DE_PACKAGE via luxpkg..."
    # Note: For Niri and SwayFX, the metapackage will include 'tuigreet' as the default
    # display manager. It is a lightweight, terminal-based login screen.
    # For KDE, it will use SDDM. For Xfce/LXQt, it will use LightDM.
    # We assume luxpkg is already installed and configured in the base system
    chroot /mnt luxpkg install "$DE_PACKAGE"
fi

# 10. Install the Kernel and Bootloader
echo "Installing kernel and bootloader..."

# Mount the necessary virtual filesystems for chroot
mount --types proc /proc /mnt/proc
mount --rbind /sys /mnt/sys
mount --make-rslave /mnt/sys
mount --rbind /dev /mnt/dev
mount --make-rslave /mnt/dev

# Copy the kernel from the LiveCD to the new system
cp /root/vmlinuz-ariax /mnt/boot/vmlinuz-ariax
cp /root/initramfs-ariax.img /mnt/boot/initramfs-ariax.img

# Install GRUB (UEFI)
chroot /mnt grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=Ariax
chroot /mnt grub-mkconfig -o /boot/grub/grub.cfg

# Unmount the virtual filesystems
umount -l /mnt/dev
umount -l /mnt/sys
umount -l /mnt/proc

echo "Kernel and bootloader installed."
echo "Installation complete. You can now reboot."
