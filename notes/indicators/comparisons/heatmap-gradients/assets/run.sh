#!/usr/bin/env bash

DOWN=../../../shared
UP=../comparisons/heatmap-gradients/assets

cd $DOWN
./make-study.sh $UP s01
cd $UP
