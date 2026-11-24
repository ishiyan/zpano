#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../../"
cargo run --release --bin istudy -- src/cmd/istudy/settings.json src/cmd/istudy/
