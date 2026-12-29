#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/../../.." && pwd)
(cd "$root/go" && go build ./cmd/ifres)
(cd "$root/rs" && cargo build --release --bin ifres)
(cd "$root/zig" && zig build ifres-exe -Doptimize=ReleaseSafe)
