#!/usr/bin/env bash
# Regression test: an input-driven bot plays the whole campaign, new game to
# credits, headless. Prints "CAMPAIGN OK" and exits 0 when every stage can be
# finished. Add a stage number to test one stage:  tools/validate.sh 5
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
if [ $# -ge 1 ]; then
	"$GODOT" --headless --path . --fixed-fps 30 -- --stage="$1" --bot --god --nosave --nointro 2>&1 | grep -E "BOT|SCRIPT ERROR" || true
else
	out=$("$GODOT" --headless --path . --fixed-fps 30 -- --campaign 2>&1 | grep -E "BOT (OK|FAIL)|CAMPAIGN|SCRIPT ERROR" || true)
	echo "$out"
	echo "$out" | grep -q "CAMPAIGN OK"
	! echo "$out" | grep -q "SCRIPT ERROR"
fi
