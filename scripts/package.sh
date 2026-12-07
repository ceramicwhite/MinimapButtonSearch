#!/usr/bin/env bash
# Builds dist/MinimapButtonSearch-<version>.zip with the addon folder in it, ready to unzip into Interface/AddOns.
set -euo pipefail
cd "$(dirname "$0")/.."
version="$(sed -n 's/^## Version: *//p' MinimapButtonSearch.toc | tr -d '\r')"
rm -rf dist/MinimapButtonSearch && mkdir -p dist/MinimapButtonSearch
cp MinimapButtonSearch*.toc MinimapButtonSearch.lua CHANGELOG.md LICENSE README.md dist/MinimapButtonSearch/
(cd dist && rm -f "MinimapButtonSearch-$version.zip" && zip -qr "MinimapButtonSearch-$version.zip" MinimapButtonSearch)
rm -rf dist/MinimapButtonSearch
echo "dist/MinimapButtonSearch-$version.zip"
