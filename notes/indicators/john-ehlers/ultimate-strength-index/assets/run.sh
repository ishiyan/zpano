#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
assets=$PWD
shared=$(cd "${INDICATOR_SHARED:-../../../shared}" && pwd)
python3 inputs.py
charts=()
for settings in s[0-9][0-9].json; do
    name=${settings%.json}
    if [[ $name == s03 ]]; then
        tmp=$(mktemp -d)
        trap 'rm -f "$tmp/chart-data.json" "$tmp/chart-layout.json"; rmdir "$tmp"' EXIT
        "${ISTUDY:-$shared/../../../go/istudy}" "$assets/$settings" "$tmp/chart"
        python3 - "$tmp/chart-data.json" <<'PY'
import json
import sys
from pathlib import Path

path = Path(sys.argv[1])
chart = json.loads(path.read_text())
series = chart['series']
current = series['usi28']['data']
for index, point in enumerate(series['lagged']['data']):
    point['value'] = current[index - 2]['value'] if index >= 2 else None
path.write_text(json.dumps(chart))
PY
        node "$shared/make-study.cjs" "$tmp/chart-data.json" "$tmp/chart-layout.json" "$name.html"
    else
        "$shared/make-study.sh" "$assets" "$name"
    fi
    charts+=("$name.html")
done
python3 -B analysis.py
python3 -B figures.py
if [[ ${1:-} == --svg ]]; then
    node "$shared/skills/indicator-description/scripts/export-svg.cjs" "${charts[@]}"
fi
