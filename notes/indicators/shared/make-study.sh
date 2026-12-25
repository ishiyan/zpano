#!/usr/bin/env bash

UP=$1
NAME=$2

# Select which istudy binary to use
ISTUDY=../../../go/istudy
# ISTUDY=../../../rs/target/release/istudy
# ISTUDY=../../../zig/zig-out/bin/istudy

$ISTUDY $UP/$NAME.json tmp
ls -al tmp-*
node ./make-study.cjs tmp-data.json tmp-layout.json $UP/$NAME.html
ls -al $UP/$NAME.html

rm -rf tmp-data.json
rm -rf tmp-layout.json
