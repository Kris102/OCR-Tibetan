#!/bin/bash
# Installs OCR Tibetan for you only. No admin password needed. Safe to run again to update.
set -euo pipefail
cd "$(dirname "$0")"
DIR="${OCR_DIR:-$HOME/Library/Application Support/OCR Tibetan}"
APP="${OCR_APP:-$HOME/Applications/OCR Tibetan.app}"
MODEL_URL="https://huggingface.co/BDRC/Bod_uchen_tesseract/resolve/05adcb4373f1a8b80c4b1f377b4ee93ca3a5f6e3/bod_uchen.traineddata"
MODEL_SHA="c79403de88a64073914109242a5188e1ed0dbfbea65c0aa9b93896e4f02b5e3e"
stop(){ echo "$1" >&2; exit 1; }
good(){ [ -f "$1" ] && [ "$(shasum -a 256 "$1" | cut -d' ' -f1)" = "$MODEL_SHA" ]; }

[ "$(uname)" = Darwin ] || stop "OCR Tibetan only works on a Mac."
xcode-select -p >/dev/null 2>&1 || stop "Apple's Command Line Tools are missing. Run: xcode-select --install   then run this again."
NODE="$(command -v node)" || stop "Node is missing. Install it from https://nodejs.org (or: brew install node), then run this again."
command -v npm >/dev/null || stop "npm is missing. It comes with Node: https://nodejs.org"

mkdir -p "$DIR" "$(dirname "$APP")"
cp src/read.js src/worker.js src/ocr.sh src/prep.swift package.json package-lock.json "$DIR/"
chmod +x "$DIR/ocr.sh"
"$NODE" -p process.execPath > "$DIR/node-path"

echo "1/4 Getting the reading engine..."
(cd "$DIR" && npm ci --ignore-scripts --no-audit --no-fund --loglevel=error >/dev/null)

echo "2/4 Getting the Tibetan model (9 MB)..."
if ! good "$DIR/bod_uchen.traineddata"; then
  curl -fL --retry 2 -sS -o "$DIR/model.part" "$MODEL_URL"
  good "$DIR/model.part" || { rm -f "$DIR/model.part"; stop "The model did not download correctly. Run this again."; }
  mv "$DIR/model.part" "$DIR/bod_uchen.traineddata"
fi

echo "3/4 Building the picture cleaner..."
swiftc -O "$DIR/prep.swift" -o "$DIR/prep"

echo "4/4 Making the app..."
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
"$NODE" -e 'const f=require("fs");f.writeFileSync(process.argv[2],f.readFileSync(process.argv[1],"utf8").split("__DIR__").join(process.argv[3].replace(/[\\"]/g,"\\$&")))' src/app.applescript "$W/app.applescript" "$DIR"
osacompile -o "$W/a.app" "$W/app.applescript"
R="$W/a.app/Contents/Resources"; P="$W/a.app/Contents/Info.plist"; B=/usr/libexec/PlistBuddy
cp src/icon.icns "$R/droplet.icns"; rm -f "$R/Assets.car"
$B -c "Delete :CFBundleIconName" "$P" 2>/dev/null || true
$B -c "Add :CFBundleIdentifier string io.github.kris102.ocr-tibetan" "$P" 2>/dev/null || $B -c "Set :CFBundleIdentifier io.github.kris102.ocr-tibetan" "$P"
$B -c "Add :LSUIElement bool true" "$P" 2>/dev/null || true
codesign --force --deep -s - "$W/a.app" 2>/dev/null
[ -d "$APP" ] && rm -rf "$APP"
mv "$W/a.app" "$APP"
echo "Done. Press Cmd+Space, type OCR Tibetan and press Return."
