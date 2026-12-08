#!/usr/bin/env bash
# build-bot.sh - Automates the compilation of Ariax packages

set -e

PORTS_DIR="${PORTS_DIR:-$HOME/projects/ariax-ports}"
OUTPUT_DIR="${OUTPUT_DIR:-$HOME/ariax-binaries}"
LUXPKG_BIN="${LUXPKG_BIN:-./target/release/luxpkg}"

if [ ! -x "$LUXPKG_BIN" ]; then
    echo "Error: luxpkg binary not found at $LUXPKG_BIN. Run 'cargo build --release' first."
    exit 1
fi

mkdir -p "$OUTPUT_DIR"
FAILED_PKGS=()

build_package() {
    local luxfile="$1"
    local pkgname=$(grep '^pkgname=' "$luxfile" | cut -d'"' -f2)
    local pkgver=$(grep '^pkgver=' "$luxfile" | cut -d'"' -f2)
    
    echo "Building $pkgname-$pkgver..."
    
    # We run luxpkg package and capture its exit status
    if "$LUXPKG_BIN" package "$luxfile"; then
        mv "$pkgname-$pkgver.lux" "$OUTPUT_DIR/"
        echo "Success: $pkgname-$pkgver.lux added to $OUTPUT_DIR"
    else
        echo "Failed to build $pkgname"
        FAILED_PKGS+=("$pkgname")
    fi
}

echo "Scanning for recipes in $PORTS_DIR..."
# We use a while read loop with process substitution to avoid the subshell issue
while read -r recipe; do
    if grep -q '^source=""' "$recipe"; then
        echo "Skipping metapackage: $(basename $(dirname $recipe))"
        continue
    fi
    
    build_package "$recipe"
done < <(find "$PORTS_DIR" -name 'Luxfile' -type f)

echo "----------------------------------------"
echo "Build process complete."
if [ ${#FAILED_PKGS[@]} -gt 0 ]; then
    echo "The following packages failed to build:"
    printf '%s\n' "${FAILED_PKGS[@]}"
else
    echo "All packages built successfully."
fi
echo "Packages are in $OUTPUT_DIR"
