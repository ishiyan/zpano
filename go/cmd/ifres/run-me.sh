#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
go run . --summary settings.json >output.txt
