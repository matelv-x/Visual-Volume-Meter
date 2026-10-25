#!/usr/bin/env bash
set -euo pipefail

TARGET="${1:-/home/pi/sg1_v4/web/debug.htm}"
BEGIN_MARKER="<!-- BEGIN STARGATE VISUAL VOLUME METER ADD-ON -->"
END_MARKER="<!-- END STARGATE VISUAL VOLUME METER ADD-ON -->"
[ -f "$TARGET" ] || { echo "ERROR: Target file not found: $TARGET" >&2; exit 1; }

TARGET_ENV="$TARGET" BEGIN_ENV="$BEGIN_MARKER" END_ENV="$END_MARKER" python3 <<'PY'
from pathlib import Path
import os
import re

path = Path(os.environ["TARGET_ENV"])
begin = os.environ["BEGIN_ENV"]
end = os.environ["END_ENV"]
text = path.read_text(encoding="utf-8", errors="replace")
pattern = re.compile(r"\s*" + re.escape(begin) + r".*?" + re.escape(end) + r"\s*", re.DOTALL)
updated, count = pattern.subn("\n", text, count=1)
if count == 0:
    raise SystemExit("ERROR: Visual Volume Meter marker was not found")
path.write_text(updated, encoding="utf-8")
PY

echo "Visual Volume Meter removed surgically from:"
echo "  $TARGET"
