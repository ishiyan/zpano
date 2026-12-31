#!/usr/bin/env bash
set -euo pipefail
assets=$(cd "$(dirname "$0")" && pwd)
shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
scripts=$shared/skills/indicator-description/scripts
scratch=$(mktemp -d)
trap 'rm -f "$scratch/response" "$scratch/data.json" "$scratch/layout.json"; rmdir "$scratch"' EXIT

for recipe in step-up ramp-reversal; do
    node "$scripts/generate-synthetic.cjs" "$assets/$recipe.json" "$assets/$recipe.csv"
done
(cd "$assets/../../../../../go" && go build -o "$scratch/response" "$assets/response.go")
charts=()
for settings in "$assets"/s[0-9][0-9].json "$assets"/fr[0-9][0-9].json; do
    name=$(basename "$settings" .json)
    if [[ $name == fr* ]]; then
        "$scratch/response" "$scratch/layout.json" < "$settings" > "$scratch/data.json"
        node "$shared/make-fres.cjs" "$scratch/data.json" "$scratch/layout.json" "$assets/$name.html"
    else
        "$shared/make-study.sh" "$assets" "$name"
    fi
    charts+=("$assets/$name.html")
done
if [[ ${1:-} == --svg ]]; then
    node "$scripts/export-svg.cjs" "${charts[@]}"
fi
