#!/usr/bin/env bash
# Builds dist/AnglersGuild-<version>.zip, ready to unzip into Interface/AddOns
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(grep -m1 '^## Version:' AnglersGuild/AnglersGuild.toc | awk '{print $3}')
mkdir -p dist
cp LICENSE AnglersGuild/LICENSE.txt
cp README.md AnglersGuild/README.md
rm -f "dist/AnglersGuild-$VERSION.zip"
zip -qr "dist/AnglersGuild-$VERSION.zip" AnglersGuild AnglersGuild_Data -x '*.DS_Store'
rm AnglersGuild/LICENSE.txt AnglersGuild/README.md
echo "dist/AnglersGuild-$VERSION.zip"
