#!/usr/bin/env bash
# Rebuilds app/assets/3d_viewer/vendor/three-bundle.min.js from three.js.
# Needs Node.js 18+ and internet access once (npm install).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="${TMPDIR:-/tmp}/r1-campus-viewer-build"
THREE_VERSION="${THREE_VERSION:-0.160.1}"
ESBUILD_VERSION="${ESBUILD_VERSION:-0.21.5}"
OUT_DIR="$ROOT/app/assets/3d_viewer/vendor"

mkdir -p "$BUILD_DIR" "$OUT_DIR"
cd "$BUILD_DIR"

if [ ! -d node_modules/three ]; then
  npm init -y >/dev/null
  npm install --no-audit --no-fund "three@$THREE_VERSION" "esbuild@$ESBUILD_VERSION"
fi

./node_modules/.bin/esbuild "$ROOT/tools/viewer_entry.js" \
  --bundle \
  --minify \
  --format=iife \
  --target=es2018 \
  --outfile="$OUT_DIR/three-bundle.min.js"

echo "Wrote $OUT_DIR/three-bundle.min.js ($(wc -c < "$OUT_DIR/three-bundle.min.js") bytes)"
