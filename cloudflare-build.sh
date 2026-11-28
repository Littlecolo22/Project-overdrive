#!/usr/bin/env bash
set -euo pipefail

# Install Binaryen so the exported Godot WebAssembly stays below Cloudflare Pages' 25 MiB file limit.
curl -L --fail --retry 3 "https://github.com/WebAssembly/binaryen/releases/download/version_133/binaryen-version_133-node.tar.gz" -o /tmp/binaryen.tar.gz
tar -xzf /tmp/binaryen.tar.gz -C /tmp
WASM_OPT_JS=$(find /tmp/binaryen-version_133 -name wasm-opt.js -print -quit)
test -n "$WASM_OPT_JS"

GODOT_VERSION="4.3"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/4.3.stable"
mkdir -p /tmp/godot "$TEMPLATE_DIR"

curl -L --fail --retry 3 "https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip" -o /tmp/godot/godot.zip
unzip -oq /tmp/godot/godot.zip -d /tmp/godot
curl -L --fail --retry 3 "https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz" -o /tmp/godot/templates.tpz
unzip -oq /tmp/godot/templates.tpz -d /tmp/godot/templates
cp -a /tmp/godot/templates/templates/. "$TEMPLATE_DIR/"

GODOT="/tmp/godot/Godot_v4.3-stable_linux.x86_64"
chmod +x "$GODOT"

# Import and parse all project scripts before exporting.
"$GODOT" --headless --editor --path . --quit

mkdir -p build/web
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
test -s build/web/index.html
test -s build/web/index.wasm

# Optimize the engine binary. Pages rejects any individual asset larger than 25 MiB.
node "$WASM_OPT_JS" -Oz --enable-bulk-memory-opt --enable-bulk-memory --enable-exception-handling --strip-debug --strip-producers build/web/index.wasm -o /tmp/index.optimized.wasm
mv /tmp/index.optimized.wasm build/web/index.wasm
# Store the WebAssembly as a pre-compressed gzip asset. Cloudflare Pages applies
# the matching Content-Encoding header so browsers transparently decompress it.
gzip -9 -c build/web/index.wasm > /tmp/index.wasm.gz
mv /tmp/index.wasm.gz build/web/index.wasm

# Avoid stale JavaScript/WebAssembly/PCK combinations after a Pages deployment.
# The wasm is served pre-compressed, so its encoding and MIME type must match.
cat > build/web/_headers <<'HEADERS'
/*
  Cache-Control: no-store, no-cache, must-revalidate
/index.wasm
  Content-Type: application/wasm
  Content-Encoding: gzip
  Cache-Control: no-store, no-cache, must-revalidate
HEADERS

WASM_BYTES=$(stat -c%s build/web/index.wasm)
echo "Compressed WebAssembly size: $WASM_BYTES bytes"
if [ "$WASM_BYTES" -gt 26214400 ]; then
  echo "ERROR: compressed index.wasm still exceeds Cloudflare Pages' 25 MiB limit."
  exit 1
fi
