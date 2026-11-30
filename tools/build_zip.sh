#!/usr/bin/env bash
# Builds dist/AnglersGuildForever-<version>.zip, ready to unzip into Interface/AddOns
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(grep -m1 '^## Version:' AnglersGuildForever/AnglersGuildForever.toc | awk '{print $3}')
mkdir -p dist
cp LICENSE AnglersGuildForever/LICENSE.txt
cp README.md AnglersGuildForever/README.md
rm -f "dist/AnglersGuildForever-$VERSION.zip"
zip -qr "dist/AnglersGuildForever-$VERSION.zip" AnglersGuildForever AnglersGuildForever_Data -x '*.DS_Store'
rm AnglersGuildForever/LICENSE.txt AnglersGuildForever/README.md
echo "dist/AnglersGuildForever-$VERSION.zip"
