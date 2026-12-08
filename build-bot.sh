#!/usr/bin/env bash
# build-bot.sh - Automates the compilation of Ariax packages
# Reads recipes from ariax-ports, builds them, and outputs .lux files.

set -e

PORTS_DIR="${PORTS_DIR:-$HOME/projects/ariax-ports}"
OUTPUT_DIR="${OUTPUT_DIR:-$HOME/ariax-binaries}"
LUXPKG_BIN="${LUXPKG_BIN:-./target/release/luxpkg}"

if [ ! -x "$LUXPKG_BIN" ]; then
    echo "Error: luxpkg binary not found at $LUXPKG_BIN. Run 'cargo build --release' first."
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

build_package() {
    local luxfile="$1"
    local pkgname=$(grep '^pkgname=' "$luxfile" | cut -d'"' -f2)
    local pkgver=$(grep '^pkgver=' "$luxfile" | cut -d'"' -f2)
    
    echo "Building $pkgname-$pkgver..."
    
    # Run luxpkg package. This will compile and create a .lux file in the current directory.
    if "$LUXPKG_BIN" package "$luxfile"; then
        # Move the resulting .lux file to the output directory
        mv "$pkgname-$pkgver.lux" "$OUTPUT_DIR/"
        echo "Success: $pkgname-$pkgver.lux added to $OUTPUT_DIR"
    else
        echo "Failed to build $pkgname"
        return 1
    fi
}

# Find all Luxfiles in the main, community, and testing repos
echo "Scanning for recipes in $PORTS_DIR..."
find "$PORTS_DIR" -name 'Luxfile' -type f | while read -r recipe; do
    # Skip packages that are just metapackages (no source)
    if grep -q '^source=""' "$recipe"; then
        echo "Skipping metapackage: $(basename $(dirname $recipe))"
        continue
    fi
    
    build_package "$recipe"
done

echo "Build process complete. Packages are in $OUTPUT_DIR"
