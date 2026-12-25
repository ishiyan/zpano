#!/usr/bin/env bash

cd ../../../go/
go build ./cmd/istudy
ls -al ./istudy*

cd ../rs/
cargo build --release --bin istudy
ls -al ./target/release/istudy*

cd ../zig/
zig build istudy -Doptimize=ReleaseSafe
ls -al ./zig-out/bin/istudy*

cd ../notes/indicators/shared/
ls -al ../../../go/istudy*
ls -al ../../../rs/target/release/istudy*
ls -al ../../../zig/zig-out/bin/istudy*
../../../go/istudy
../../../rs/target/release/istudy
../../../zig/zig-out/bin/istudy
