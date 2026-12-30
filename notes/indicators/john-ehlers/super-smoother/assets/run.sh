#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob
assets=$(cd "$(dirname "$0")" && pwd)
shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
charts=()
for settings in "$assets"/s[0-9][0-9]*.json "$assets"/fr[0-9][0-9]*.json; do
    name=$(basename "$settings" .json)
    [[ $name =~ ^(s|fr)[0-9]+$ ]] || continue
    if [[ $name == fr* ]]; then
        "$shared/make-fres.sh" "$assets" "$name"
    else
        "$shared/make-study.sh" "$assets" "$name"
    fi
    charts+=("$assets/$name.html")
done
if (( ${#charts[@]} == 0 )); then
    echo 'No sNN.json or frNN.json settings found' >&2
    exit 1
fi
if [[ ${1:-} == --svg ]]; then
    node "$shared/skills/indicator-description/scripts/export-svg.cjs" "${charts[@]}"
fi
