#!/usr/bin/env bash
# Publication day: sets the final version everywhere, runs the tests, builds the zip.
# Usage: tools/release.sh 1.4.0
set -euo pipefail
cd "$(dirname "$0")/.."
V="$1"
OLD=$(grep -m1 '^## Version:' AnglersGuildForever/AnglersGuildForever.toc | awk '{print $3}')
sed -i "s/ns.VERSION = \"$OLD\"/ns.VERSION = \"$V\"/" AnglersGuildForever/Config.lua
sed -i "s/## Version: $OLD$/## Version: $V/" AnglersGuildForever/AnglersGuildForever.toc
sed -i "s/$OLD\*\*/$V**/; s/(v$OLD)/(v$V)/" README.md
grep -q "^## $V " CHANGELOG.md || sed -i "0,/^## /s//## $V - $(date +%F)\n\nPremière version publique (CurseForge, GitHub).\n\n## /" CHANGELOG.md
lua5.1 tools/test_harness.lua | tail -1
bash tools/build_zip.sh
echo "ready: dist/AnglersGuildForever-$V.zip"
