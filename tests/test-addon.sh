#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/visual-volume-meter-test.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/web/.stellar-archive-addon/managed/original-nav-pages" \
  "$TMP/web/.stellar-archive-addon/originals/original-nav-pages"

cat > "$TMP/web/debug.htm" <<'HTML'
<html><body>
<button class="controlButton" action="volume_down">Volume Down</button>
<button class="controlButton" action="volume_up">Volume Up</button>
</body></html>
HTML
cp "$TMP/web/debug.htm" "$TMP/web/.stellar-archive-addon/managed/original-nav-pages/debug.htm"
cp "$TMP/web/debug.htm" "$TMP/web/.stellar-archive-addon/originals/original-nav-pages/debug.htm"

"$ROOT/install.sh" "$TMP/web/debug.htm"
"$ROOT/install.sh" "$TMP/web/.stellar-archive-addon/managed/original-nav-pages/debug.htm"
"$ROOT/install.sh" "$TMP/web/.stellar-archive-addon/originals/original-nav-pages/debug.htm"

for page in \
  "$TMP/web/debug.htm" \
  "$TMP/web/.stellar-archive-addon/managed/original-nav-pages/debug.htm" \
  "$TMP/web/.stellar-archive-addon/originals/original-nav-pages/debug.htm"; do
  grep -q "BEGIN STARGATE VISUAL VOLUME METER ADD-ON" "$page"
  ! grep -q "BEGIN STARGATE VOLUME PERCENT DISPLAY" "$page"
done

"$ROOT/restore.sh" "$TMP/web/debug.htm"
"$ROOT/restore.sh" "$TMP/web/debug.htm"

for page in \
  "$TMP/web/debug.htm" \
  "$TMP/web/.stellar-archive-addon/managed/original-nav-pages/debug.htm" \
  "$TMP/web/.stellar-archive-addon/originals/original-nav-pages/debug.htm"; do
  ! grep -q "BEGIN STARGATE VISUAL VOLUME METER ADD-ON" "$page"
  test "$(grep -c "BEGIN STARGATE VOLUME PERCENT DISPLAY" "$page")" -eq 1
  grep -q 'id="volumePercentLabel"' "$page"
  grep -q 'action="volume_down"' "$page"
  grep -q 'action="volume_up"' "$page"
done

echo "Visual Volume Meter add-on tests: PASS"
