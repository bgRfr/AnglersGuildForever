#!/usr/bin/env bash
# Builds dist/OndursShoals-<version>.zip, ready to unzip into Interface/AddOns
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(grep -m1 '^## Version:' OndursShoals/OndursShoals.toc | awk '{print $3}')
mkdir -p dist
cp LICENSE OndursShoals/LICENSE.txt
cp README.md OndursShoals/README.md
rm -f "dist/OndursShoals-$VERSION.zip"
zip -qr "dist/OndursShoals-$VERSION.zip" OndursShoals OndursShoals_Data -x '*.DS_Store'
rm OndursShoals/LICENSE.txt OndursShoals/README.md
echo "dist/OndursShoals-$VERSION.zip"
