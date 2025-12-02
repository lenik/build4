#!/bin/bash
# Build script to demonstrate build4 with various OS versions

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD4="$SCRIPT_DIR/../build4"

cd "$SCRIPT_DIR"

echo "=== Building GLib Demo for Various OS Versions ==="
echo ""

# Ubuntu 18.04 (older GLib 2.56)
echo "Building for Ubuntu 18.04..."
"$BUILD4" -t ubuntu:18.04 -p setup_debian.sh -i hello_glib -i bin/hello_glib make install || echo "Failed (may need Docker fix)"

# Ubuntu 20.04
echo ""
echo "Building for Ubuntu 20.04..."
"$BUILD4" -t ubuntu:20.04 -p setup_debian.sh -i hello_glib -i bin/hello_glib make install || echo "Failed (may need Docker fix)"

# Ubuntu 22.04 (newer GLib)
echo ""
echo "Building for Ubuntu 22.04..."
"$BUILD4" -t ubuntu:22.04 -p setup_debian.sh -i hello_glib -i bin/hello_glib make install || echo "Failed (may need Docker fix)"

# Debian Buster
echo ""
echo "Building for Debian Buster..."
"$BUILD4" -t debian:buster -p setup_debian.sh -i hello_glib -i bin/hello_glib make install || echo "Failed (may need Docker fix)"

# Debian Bullseye
echo ""
echo "Building for Debian Bullseye..."
"$BUILD4" -t debian:bullseye -p setup_debian.sh -i hello_glib -i bin/hello_glib make install || echo "Failed (may need Docker fix)"

# Alpine Linux (different package manager)
echo ""
echo "Building for Alpine Linux 3.12..."
"$BUILD4" -t alpine:3.12 -p setup_alpine.sh -i hello_glib -i bin/hello_glib make install || echo "Failed (may need Docker fix)"

echo ""
echo "=== Build Summary ==="
echo "Built binaries are in:"
ls -la build4/*/hello_glib 2>/dev/null || echo "No builds completed yet"
echo ""
echo "To test a binary:"
echo "  docker run --rm -v \$(pwd)/build4/ubuntu-18.04:/app ubuntu:18.04 /app/hello_glib"

