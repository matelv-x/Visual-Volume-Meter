#!/usr/bin/env bash
set -euo pipefail

TARGET="${1:-/home/pi/sg1_v4/web/debug.htm}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_SNIPPET="${SCRIPT_DIR}/snippets/volume-percent-display.html"
BEGIN_MARKER="<!-- BEGIN STARGATE VISUAL VOLUME METER ADD-ON -->"
END_MARKER="<!-- END STARGATE VISUAL VOLUME METER ADD-ON -->"
BASE_BEGIN="<!-- BEGIN STARGATE VOLUME PERCENT DISPLAY -->"
BASE_END="<!-- END STARGATE VOLUME PERCENT DISPLAY -->"

[ -f "$TARGET" ] || { echo "ERROR: Target file not found: $TARGET" >&2; exit 1; }
[ -f "$BASE_SNIPPET" ] || { echo "ERROR: Percentage display snippet not found: $BASE_SNIPPET" >&2; exit 1; }

TARGET_ENV="$TARGET" \
BASE_SNIPPET_ENV="$BASE_SNIPPET" \
BEGIN_ENV="$BEGIN_MARKER" \
END_ENV="$END_MARKER" \
BASE_BEGIN_ENV="$BASE_BEGIN" \
BASE_END_ENV="$BASE_END" \
python3 <<'PY'
from pathlib import Path
import os
import re

primary = Path(os.environ["TARGET_ENV"]).resolve()
base_snippet = Path(os.environ["BASE_SNIPPET_ENV"]).read_text(encoding="utf-8").strip()
begin = os.environ["BEGIN_ENV"]
end = os.environ["END_ENV"]
base_begin = os.environ["BASE_BEGIN_ENV"]
base_end = os.environ["BASE_END_ENV"]

targets = [primary]
if primary.parent.name == "web":
    web_root = primary.parent
    targets.extend((
        web_root / ".stellar-archive-addon/managed/original-nav-pages/debug.htm",
        web_root / ".stellar-archive-addon/originals/original-nav-pages/debug.htm",
    ))

visual_pattern = re.compile(
    r"\s*" + re.escape(begin) + r".*?" + re.escape(end) + r"\s*",
    re.DOTALL,
)
base_pattern = re.compile(
    re.escape(base_begin) + r".*?" + re.escape(base_end),
    re.DOTALL,
)
volume_up_button = re.compile(
    r'(<button\b[^>]*\baction=["\']volume_up["\'][^>]*>.*?</button>)',
    re.IGNORECASE | re.DOTALL,
)

changed = []
for path in targets:
    if not path.is_file():
        continue
    text = path.read_text(encoding="utf-8", errors="replace")
    text, visual_count = visual_pattern.subn(
        lambda _match: "\n" + base_snippet + "\n",
        text,
        count=1,
    )
    if visual_count == 0 and not base_pattern.search(text):
        match = volume_up_button.search(text)
        if not match:
            raise SystemExit(f"ERROR: Volume Up button not found in {path}")
        text = text[:match.end()] + "\n" + base_snippet + text[match.end():]
    if len(base_pattern.findall(text)) != 1:
        raise SystemExit(f"ERROR: expected one percentage display in {path}")
    if begin in text or end in text:
        raise SystemExit(f"ERROR: visual meter markers remain in {path}")
    path.write_text(text, encoding="utf-8")
    changed.append(path)

if not changed:
    raise SystemExit("ERROR: no debug pages were updated")
for path in changed:
    print(f"Visual colors removed; percentage display retained: {path}")
PY

echo "Visual Volume Meter color segments removed surgically."
echo "Volume buttons and the live VOL n% display remain available."
