#!/bin/sh
# Web surumunu build/site klasorune hazirlar.
set -e
cd "$(dirname "$0")/.."
mkdir -p build/web build/site
touch build/.gdignore
godot --headless --path . --export-release Web build/web/index.html 2>&1 | grep -E 'ERROR|error' || true
cp build/web/index.js build/site/engine.js
cp build/web/index.pck build/site/game.bin
for w in audio.worklet audio.position.worklet; do cp build/web/index.$w.js build/site/engine.$w.js; done
gzip -9 -n -c build/web/index.wasm > build/site/engine.bin
W=$(wc -c < build/web/index.wasm); P=$(wc -c < build/web/index.pck)
sed "s|/\*SIZES\*/{}|{\"engine.wasm\":$W,\"game.bin\":$P}|" web/index.html > build/site/index.html
cp assets/ui/logo_tr.png build/site/logo.png
ls -l build/site
