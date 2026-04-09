#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")" && pwd)"
SOURCE_SCRIPT="$REPO_ROOT/bin/nosleep"
INSTALL_DIR="${1:-$HOME/.local/bin}"
TARGET_SCRIPT="$INSTALL_DIR/nosleep"

mkdir -p "$INSTALL_DIR"
cp "$SOURCE_SCRIPT" "$TARGET_SCRIPT"
chmod 755 "$TARGET_SCRIPT"

echo "Installed: $TARGET_SCRIPT"
echo "If needed, add $INSTALL_DIR to your PATH."
