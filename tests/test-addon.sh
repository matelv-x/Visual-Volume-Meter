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

cat > "$TMP/web/debug-legacy.htm" <<'HTML'
<html>
<head>
<style>
  .volume-meter-wrap { display: flex; }
  .volume-buttons-wrap { display: flex; }
</style>
</head>
<body>
<h4>Sound & Volume</h4>
<div class="volume-meter-wrap">
  <div class="volume-buttons-wrap">
    <button class="controlButton" action="volume_up">Volume Up</button>
    <button class="controlButton" action="volume_down">Volume Down</button>
  </div>
  <div class="volume-meter-panel">
    <div id="volumeMeter" class="volume-meter" aria-label="Current volume level"></div>
    <div id="volumeMeterLabel" class="volume-meter-label">VOL 0%</div>
  </div>
</div>
<hr />
<!-- REAL AUDIO VOLUME METER -->
<script type="text/javascript">
  function initialize_real_volume_meter() {}
  $(function() { initialize_real_volume_meter(); });
</script>
</body>
</html>
HTML

"$ROOT/install.sh" "$TMP/web/debug.htm"
"$ROOT/install.sh" "$TMP/web/.stellar-archive-addon/managed/original-nav-pages/debug.htm"
"$ROOT/install.sh" "$TMP/web/.stellar-archive-addon/originals/original-nav-pages/debug.htm"
"$ROOT/install.sh" "$TMP/web/debug-legacy.htm"

# Updating an already installed page must remain idempotent.
"$ROOT/install.sh" "$TMP/web/debug.htm"

for page in \
  "$TMP/web/debug.htm" \
  "$TMP/web/.stellar-archive-addon/managed/original-nav-pages/debug.htm" \
  "$TMP/web/.stellar-archive-addon/originals/original-nav-pages/debug.htm"; do
  grep -q "BEGIN STARGATE VISUAL VOLUME METER ADD-ON" "$page"
  ! grep -q "BEGIN STARGATE VOLUME PERCENT DISPLAY" "$page"
done

python3 - "$TMP/web/debug.htm" "$TMP/web/debug-legacy.htm" <<'PY'
from pathlib import Path
import re
import sys

for raw_path in sys.argv[1:]:
    path = Path(raw_path)
    text = path.read_text(encoding="utf-8")
    assert text.count("BEGIN STARGATE VISUAL VOLUME METER ADD-ON") == 1, path
    assert len(re.findall(r'id=["\']volumeMeter["\']', text)) == 1, path
    assert len(re.findall(r'id=["\']volumeMeterLabel["\']', text)) == 1, path
    down = list(re.finditer(r'<button\b[^>]*\baction=["\']volume_down["\']', text, re.IGNORECASE))
    up = list(re.finditer(r'<button\b[^>]*\baction=["\']volume_up["\']', text, re.IGNORECASE))
    assert len(down) == 1, path
    assert len(up) == 1, path
    assert len(re.findall(r'function\s+initialize_real_volume_meter\s*\(', text)) == 1, path
    assert "REAL AUDIO VOLUME METER" not in text, path
    assert "Current volume level" not in text, path
    assert down[0].start() < up[0].start(), path
PY

"$ROOT/restore.sh" "$TMP/web/debug.htm"
"$ROOT/restore.sh" "$TMP/web/debug.htm"
"$ROOT/restore.sh" "$TMP/web/debug-legacy.htm"

for page in \
  "$TMP/web/debug.htm" \
  "$TMP/web/debug-legacy.htm" \
  "$TMP/web/.stellar-archive-addon/managed/original-nav-pages/debug.htm" \
  "$TMP/web/.stellar-archive-addon/originals/original-nav-pages/debug.htm"; do
  ! grep -q "BEGIN STARGATE VISUAL VOLUME METER ADD-ON" "$page"
  test "$(grep -c "BEGIN STARGATE VOLUME PERCENT DISPLAY" "$page")" -eq 1
  grep -q 'id="volumePercentLabel"' "$page"
  grep -q 'action="volume_down"' "$page"
  grep -q 'action="volume_up"' "$page"
done

echo "Visual Volume Meter add-on tests: PASS"
