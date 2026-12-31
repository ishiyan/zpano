#!/usr/bin/env bash
set -euo pipefail
assets=$(cd "$(dirname "$0")" && pwd)
shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
python3 "$assets/inputs.py"
charts=()
for settings in "$assets"/s[0-9][0-9].json; do
    name=$(basename "$settings" .json)
    "$shared/make-study.sh" "$assets" "$name"
    charts+=("$assets/$name.html")
done
if [[ ${1:-} == --svg ]]; then
    node "$shared/skills/indicator-description/scripts/export-svg.cjs" "${charts[@]}"
fi
