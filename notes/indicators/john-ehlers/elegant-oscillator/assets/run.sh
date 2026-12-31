#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
assets=$PWD
shared=$(cd "${INDICATOR_SHARED:-../../../shared}" && pwd)
python3 inputs.py
charts=()
for settings in s[0-9][0-9].json; do
    name=${settings%.json}
    "$shared/make-study.sh" "$assets" "$name"
    charts+=("$assets/$name.html")
done
python3 -B analysis.py
if [[ ${1:-} == --svg ]]; then
    node "$shared/skills/indicator-description/scripts/export-svg.cjs" "${charts[@]}"
fi
