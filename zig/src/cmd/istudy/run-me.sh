#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../../"
zig build istudy -- src/cmd/istudy/settings.json src/cmd/istudy/
