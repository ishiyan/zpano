#!/usr/bin/env bash

cd ../../../go/
go build ./cmd/ifres
ls -al ./ifres*

cd ../rs/
cargo build --release --bin ifres
ls -al ./target/release/ifres*

cd ../zig/
zig build ifres -Doptimize=ReleaseSafe
ls -al ./zig-out/bin/ifres*

cd ../notes/indicators/shared/
ls -al ../../../go/ifres*
ls -al ../../../rs/target/release/ifres*
ls -al ../../../zig/zig-out/bin/ifres*
../../../go/ifres
../../../rs/target/release/ifres
../../../zig/zig-out/bin/ifres
