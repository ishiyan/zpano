#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
npm run build
node --loader ./loader.js dist/cmd/ifres/main.js --summary cmd/ifres/settings.json >cmd/ifres/output.txt
