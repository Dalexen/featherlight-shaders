#!/bin/sh
# Builds the zip that goes into the shaderpacks folder.
set -e
cd "$(dirname "$0")/.."
VERSION=${1:-1.0.0}
mkdir -p dist
rm -f "dist/Featherlight-$VERSION.zip"
zip -qrX "dist/Featherlight-$VERSION.zip" shaders LICENSE README.md -x '*.DS_Store'
echo "dist/Featherlight-$VERSION.zip"
