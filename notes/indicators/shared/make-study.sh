#!/usr/bin/env bash
set -euo pipefail

shared=$(cd "$(dirname "$0")" && pwd)
assets=${1:?expected assets directory}
name=${2:?expected settings basename}
binary=${ISTUDY:-"$shared/../../../go/istudy"}
tmp=$(mktemp -d)
trap 'rm -f "$tmp/chart-data.json" "$tmp/chart-layout.json"; rmdir "$tmp"' EXIT
"$binary" "$assets/$name.json" "$tmp/chart"
node "$shared/make-study.cjs" "$tmp/chart-data.json" "$tmp/chart-layout.json" "$assets/$name.html"
