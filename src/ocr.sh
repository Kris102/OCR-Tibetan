#!/bin/bash
# OCR Tibetan: drag over text, get it on the clipboard. Give it a picture's path to read that instead.
D="$(cd "$(dirname "$0")" && pwd)"; export LANG=en_US.UTF-8
# apps do not see your terminal's settings, so install.sh writes down where Node is
for N in "$(cat "$D/node-path" 2>/dev/null)" /opt/homebrew/bin/node /usr/local/bin/node; do [ -x "$N" ] && break; done
[ -x "$N" ] || { echo "NONODE"; exit 0; }
T=$(mktemp -d "${TMPDIR:-/tmp}/ocrbo.XXXXXX") || exit 1; trap 'rm -rf "$T"' EXIT
if [ -n "$1" ]; then P="$1"; else "$D/prep" --ask || { echo "NOPERM"; exit 0; }; P="$T/shot.png"; /usr/sbin/screencapture -i -x "$P"; [ -s "$P" ] || { echo "CANCEL"; exit 0; }; fi
for m in plain busy; do for h in 40 72 96; do for p in 12 20 30; do mkdir -p "$T/$m/$h-$p"; MODE=$m PAD=$p "$D/prep" "$P" "$T/$m/$h-$p" "" $h >/dev/null & done; done; wait; done
ls "$T"/*/72-20/line0.png >/dev/null 2>&1 || { echo "NOTEXT"; exit 0; }
R=$("$N" "$D/read.js" "$T" 2>"$D/last-error.txt") || { echo "FAIL"; exit 0; }
[ -n "$R" ] || { echo "NOTEXT"; exit 0; }
printf %s "$R" > "$T/out.txt"; [ -n "$OCR_NOCOPY" ] || /usr/bin/pbcopy < "$T/out.txt"; printf 'OK\n%s' "$R"
