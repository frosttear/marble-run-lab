#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

output=build/edgeone
browser_cache=false
if [[ ${1:-} == --github-pages ]]; then
  output=build/web
  browser_cache=true
fi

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
  # unzip preserves the executable mode stored in the official release ZIP.
  if [[ ! -x "$GODOT_BIN" ]]; then
    echo "The extracted Godot editor is not executable in this build environment." >&2
    exit 126
  fi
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
wasm_hash=$(sha256sum "$scratch/index.wasm" | cut -d ' ' -f 1)
wasm_asset="engine/$wasm_hash.wasm.bin"
mkdir -p "$scratch/engine" "$output/engine"
mkdir -p "$output/loading-art"
cp web/loading-art/*.webp "$output/loading-art/"
gzip -9nc "$scratch/index.wasm" > "$scratch/$wasm_asset"
if [[ "$browser_cache" == false ]]; then
  rm "$scratch/index.wasm"
fi
loader_hash=$(sha256sum web/edgeone-wasm.js | cut -d ' ' -f 1)
loader_asset="engine/$loader_hash.js"
cp web/edgeone-wasm.js "$scratch/$loader_asset"
cp edgeone.json "$scratch/"
sed -i '/<script src="index.js"><\/script>/i\  <script src="__WASM_LOADER__" data-wasm="__WASM_ASSET__" data-cache="__BROWSER_CACHE__"></script>' "$scratch/index.html"
sed -i "s|__WASM_LOADER__|$loader_asset|; s|__WASM_ASSET__|$wasm_asset|; s|__BROWSER_CACHE__|$browser_cache|" "$scratch/index.html"
grep -Fq "src=\"$loader_asset\" data-wasm=\"$wasm_asset\"" "$scratch/index.html"
build_revision=$(git rev-parse --short=7 HEAD 2>/dev/null || true)
sed -i "s|__GAME_BUILD__|$build_revision|" "$scratch/index.html"

for file in "$scratch"/index.* "$scratch/edgeone.json" "$scratch/$loader_asset" "$scratch/$wasm_asset"; do
  if [[ "$browser_cache" == false && $(wc -c < "$file") -ge 25000000 ]]; then
    echo "EdgeOne file limit exceeded: $file" >&2
    exit 1
  fi
done
find "$output/engine" -maxdepth 1 -type f \( -name '*.wasm.bin' -o -name '*.js' \) -delete
for legacy in index.wasm.bin edgeone-wasm.js; do
  if [[ -f "$output/$legacy" ]]; then
    rm "$output/$legacy"
  fi
done
cp "$scratch"/index.* "$scratch/edgeone.json" "$output/"
cp "$scratch/$wasm_asset" "$scratch/$loader_asset" "$output/engine/"
