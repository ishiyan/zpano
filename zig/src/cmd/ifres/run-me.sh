#!/usr/bin/env bash

cd "$(dirname "$0")/../../../" && zig build ifres -- --summary src/cmd/ifres/settings.json >src/cmd/ifres/output.txt
