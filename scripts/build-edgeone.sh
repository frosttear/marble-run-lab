#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

version=${GODOT_VERSION:-4.6.1}
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version.stable"
release="https://github.com/godotengine/godot/releases/download/$version-stable"
editor="Godot_v$version-stable_linux.x86_64"

if [[ -z ${GODOT_BIN:-} ]]; then
  curl -fL --retry 3 "$release/$editor.zip" -o "$scratch/editor.zip"
  unzip -q "$scratch/editor.zip" -d "$scratch"
  GODOT_BIN="$scratch/$editor"
  chmod +x "$GODOT_BIN"
fi

if [[ ! -s "$templates/web_nothreads_release.zip" ]]; then
  curl -fL --retry 3 "$release/Godot_v$version-stable_export_templates.tpz" -o "$scratch/templates.tpz"
  mkdir -p "$templates"
  unzip -jo "$scratch/templates.tpz" templates/web_nothreads_release.zip -d "$templates"
fi

"$GODOT_BIN" --headless --path . --editor --import --quit
"$GODOT_BIN" --headless --path . --export-release Web "$scratch/index.html"
test -s "$scratch/index.wasm"
test -s "$scratch/index.pck"
gzip -9nc "$scratch/index.wasm" > "$scratch/index.wasm.bin"
rm "$scratch/index.wasm"
cp web/edgeone-wasm.js "$scratch/edgeone-wasm.js"
sed -i '/<script src="index.js"><\/script>/i\  <script src="edgeone-wasm.js"></script>' "$scratch/index.html"

mkdir -p build/edgeone
for file in "$scratch"/index.* "$scratch"/edgeone-wasm.js; do
  if [[ $(wc -c < "$file") -ge 25000000 ]]; then
    echo "EdgeOne file limit exceeded: $file" >&2
    exit 1
  fi
  cp "$file" build/edgeone/
done
