#!/bin/bash
# Builds "dist/OCR Tibetan.app" and "dist/OCR-Tibetan.dmg".
set -euo pipefail
cd "$(dirname "$0")"
UCHEN_URL="https://huggingface.co/BDRC/Bod_uchen_tesseract/resolve/05adcb4373f1a8b80c4b1f377b4ee93ca3a5f6e3/bod_uchen.traineddata"
UCHEN_SHA="c79403de88a64073914109242a5188e1ed0dbfbea65c0aa9b93896e4f02b5e3e"
BOD_URL="https://raw.githubusercontent.com/tesseract-ocr/tessdata_best/62367fe704461011109aafb29855b0ebb74b6f3d/bod.traineddata"
BOD_SHA="7b086e5d13fe9f04b873cfd0f71586717307cbbbe5eefb72a1d7a75d7fcf9da4"
stop(){ echo "$1" >&2; exit 1; }
good(){ [ -f "$1" ] && [ "$(shasum -a 256 "$1" | cut -d' ' -f1)" = "$2" ]; }
model(){ good "$1" "$3" && return; curl -fL --retry 2 -sS -o "$1.part" "$2"; good "$1.part" "$3" || { rm -f "$1.part"; stop "$1 did not download correctly. Run this again."; }; mv "$1.part" "$1"; }
command -v npm >/dev/null || stop "Building needs Node: https://nodejs.org"
xcode-select -p >/dev/null 2>&1 || stop "Building needs Apple's Command Line Tools: xcode-select --install"
VERSION="$(node -p 'require("./package.json").version')"

echo "1/4 Getting the reading engine and the Tibetan models..."
npm ci --ignore-scripts --no-audit --no-fund --loglevel=error >/dev/null
model bod_uchen.traineddata "$UCHEN_URL" "$UCHEN_SHA"
model bod.traineddata "$BOD_URL" "$BOD_SHA"

echo "2/4 Compiling for Apple silicon and Intel..."
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
for a in arm64 x86_64; do
  swiftc -O -target $a-apple-macos13.0 src/main.swift -o "$W/main-$a" &
  A=$!; swiftc -O -target $a-apple-macos13.0 src/prep.swift -o "$W/prep-$a"; wait $A
done

echo "3/4 Putting the app together..."
APP="$W/OCR Tibetan.app"; C="$APP/Contents"; mkdir -p "$C/MacOS" "$C/Resources/web" "$C/Resources/licenses"
lipo -create "$W/main-arm64" "$W/main-x86_64" -output "$C/MacOS/OCR Tibetan"
lipo -create "$W/prep-arm64" "$W/prep-x86_64" -output "$C/MacOS/prep"
sed "s/__VERSION__/$VERSION/" src/Info.plist > "$C/Info.plist"
cp src/icon.icns "$C/Resources/"
M=node_modules
cp src/index.html src/read.js bod_uchen.traineddata bod.traineddata $M/tesseract.js/dist/tesseract.min.js $M/tesseract.js/dist/worker.min.js $M/tesseract.js-core/tesseract-core-lstm.wasm.js "$C/Resources/web/"
cp LICENSE "$C/Resources/licenses/OCR Tibetan.txt"; cp THIRD-PARTY.md "$C/Resources/licenses/"
cp $M/tesseract.js/LICENSE.md "$C/Resources/licenses/tesseract.js.txt"; cp $M/tesseract.js-core/LICENSE "$C/Resources/licenses/tesseract.js-core.txt"
cat $M/tesseract.js/dist/*.LICENSE.txt > "$C/Resources/licenses/tesseract.js bundled parts.txt"
codesign --force -s "${SIGN_ID:--}" "$C/MacOS/prep"; codesign --force -s "${SIGN_ID:--}" "$APP"

echo "4/4 Making the DMG..."
rm -rf dist; mkdir -p dist "$W/dmg"
ditto "$APP" "dist/OCR Tibetan.app"; ditto "$APP" "$W/dmg/OCR Tibetan.app"
ln -s /Applications "$W/dmg/Applications"; cp "src/Open me first.txt" "$W/dmg/"
hdiutil create -quiet -volname "OCR Tibetan" -srcfolder "$W/dmg" -format UDZO -ov dist/OCR-Tibetan.dmg
echo "Done: dist/OCR-Tibetan.dmg"
