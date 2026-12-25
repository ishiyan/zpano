#!/usr/bin/env bash

UP=$1
NAME=$2

# Select which istudy binary to use
IFRES=../../../go/ifres
# IFRES=../../../rs/target/release/ifres
# IFRES=../../../zig/zig-out/bin/ifres

$ISTUDY $UP/$NAME.json tmp
ls -al tmp-*
node ./make-fres.cjs tmp-data.json tmp-layout.json $UP/$NAME.html
ls -al $UP/$NAME.html

rm -rf tmp-data.json
rm -rf tmp-layout.json
