#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/../../.." && pwd)
(cd "$root/go" && go build ./cmd/istudy)
(cd "$root/rs" && cargo build --release --bin istudy)
(cd "$root/zig" && zig build istudy-exe -Doptimize=ReleaseSafe)
