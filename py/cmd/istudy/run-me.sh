#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
PYTHONPATH=. python3 -m py.cmd.istudy py/cmd/istudy/settings.json py/cmd/istudy/
