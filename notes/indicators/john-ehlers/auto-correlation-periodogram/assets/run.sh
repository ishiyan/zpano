#!/usr/bin/env bash

set -euo pipefail
assets=$(cd "$(dirname "$0")" && pwd)
shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
scripts="$shared/skills/indicator-description/scripts"

for recipe in step-up tone-24 linear-period-sweep two-tones; do
    node "$scripts/generate-synthetic.cjs" "$assets/$recipe.json" "$assets/$recipe.csv"
done

charts=()
for settings in "$assets"/s[0-9][0-9].json; do
    name=$(basename "$settings" .json)
    "$shared/make-study.sh" "$assets" "$name"
    charts+=("$assets/$name.html")
done

if [[ ${1:-} == --svg ]]; then
    node "$scripts/export-svg.cjs" "${charts[@]}"
fi
