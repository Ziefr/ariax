#!/usr/bin/env bash
# integrate-luxpkg.sh - Injects luxpkg into an extracted Ariax stage3

set -e

STAGE3_DIR="${1:-./stage3-root}"
LUXPKG_BIN="${LUXPKG_BIN:-$HOME/projects/luxpkg/target/release/luxpkg}"
PORTS_DIR="${PORTS_DIR:-$HOME/projects/ariax-ports}"

if [ ! -d "$STAGE3_DIR" ]; then
    echo "Error: Stage3 directory '$STAGE3_DIR' not found."
    exit 1
fi

if [ ! -x "$LUXPKG_BIN" ]; then
    echo "Error: luxpkg binary not found at '$LUXPKG_BIN'."
    exit 1
fi

echo "Installing luxpkg into $STAGE3_DIR..."

# 1. Copy the binary
mkdir -p "$STAGE3_DIR/usr/bin"
cp "$LUXPKG_BIN" "$STAGE3_DIR/usr/bin/luxpkg"
chmod 755 "$STAGE3_DIR/usr/bin/luxpkg"

# 2. Create the repository configuration
mkdir -p "$STAGE3_DIR/etc/luxpkg"
cat > "$STAGE3_DIR/etc/luxpkg/repos.conf" << 'EOF'
BINARY_REPO="https://repo.ariax.org/binaries/x86_64"
SOURCE_REPO="https://github.com/Ziefr/ariax-ports.git"
EOF

# 3. Clone the ports tree into the system (so it works offline)
echo "Cloning ariax-ports into the system..."
mkdir -p "$STAGE3_DIR/var/db/luxpkg/ports"
git clone "$PORTS_DIR" "$STAGE3_DIR/var/db/luxpkg/ports"

echo "Done. luxpkg is integrated."
