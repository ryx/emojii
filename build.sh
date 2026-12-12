#!/bin/bash
#
# build.sh — Compiles emojii.swift and installs the binary system-wide.
#
# Usage:
#   ./build.sh            build + install to /usr/local/bin (asks for sudo)
#   ./build.sh --no-install   only build into the repo directory
#
set -euo pipefail

cd "$(dirname "$0")"

PREFIX="/usr/local/bin"
INSTALL=1

case "${1:-}" in
    --no-install) INSTALL=0 ;;
    "") ;;
    *) echo "Usage: $0 [--no-install]" >&2; exit 1 ;;
esac

echo "==> Building emojii (swiftc -O) ..."
swiftc -O emojii.swift -o emojii

if [ "$INSTALL" -eq 1 ]; then
    echo "==> Installing to $PREFIX/emojii (sudo required) ..."
    sudo cp emojii "$PREFIX/emojii"
    echo "==> Done. Try it:"
    echo "    emojii 🐷"
else
    echo "==> Done. Run it with:"
    echo "    ./emojii 🐷"
fi