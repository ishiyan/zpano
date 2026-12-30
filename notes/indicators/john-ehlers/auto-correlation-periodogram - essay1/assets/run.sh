#!/usr/bin/env bash

set -euo pipefail
assets=$(cd "$(dirname "$0")" && pwd)
shared=$(cd "$assets/../../../shared" && pwd)
skill="$shared/skills/indicator-essay"

for recipe in "$assets/tone.json" "$skill/recipes/linear-period-sweep.json" \
              "$skill/recipes/three-sinusoids.json" "$assets/noise.json"; do
    node "$skill/scripts/generate-synthetic.cjs" "$recipe" "$assets/$(basename "$recipe" .json).csv"
done

charts=()
for settings in "$assets"/s[0-9][0-9].json; do
    name=$(basename "$settings" .json)
    "$shared/make-study.sh" "$assets" "$name"
    charts+=("$assets/$name.html")
done

if [[ ${1:-} == --svg ]]; then
    node "$skill/scripts/export-svg.cjs" "${charts[@]}"
fi
