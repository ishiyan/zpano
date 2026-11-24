#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
npm run build
node --loader ./loader.js dist/cmd/istudy/main.js cmd/istudy/settings.json cmd/istudy/
