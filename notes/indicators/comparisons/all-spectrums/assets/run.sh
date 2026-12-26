#!/usr/bin/env bash

DOWN=../../../shared
UP=../comparisons/all-spectrums/assets

cd $DOWN
./make-study.sh $UP s01
cd $UP
