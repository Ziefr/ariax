#!/usr/bin/env bash
# first-boot.sh - Ariax initialization on first boot

if [ -f /etc/.ariax-first-boot-done ]; then
    exit 0
fi

set -e

echo "Starting Ariax first-boot configuration..."

# 1. Create the greeter user for tuigreet
if ! id -u greeter >/dev/null 2>&1; then
    echo "Creating greeter user..."
    useradd -r -d /var/lib/greeter -s /sbin/nologin greeter
fi

# 2. Sync luxpkg repositories
if [ -f /etc/luxpkg/repos.conf ]; then
    echo "Syncing luxpkg repositories..."
    luxpkg sync || echo "Warning: Could not sync repositories. Check network."
fi

# 3. Enable OpenRC services
echo "Enabling system services..."
rc-update add NetworkManager default
rc-update add greetd default

# 4. Set permissions for greetd
chown -R greeter:greeter /var/lib/greeter

# 5. Mark as done
touch /etc/.ariax-first-boot-done

echo "First-boot configuration complete."
