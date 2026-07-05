#!/bin/bash
png=$1; out=$2
cp -a "$png" "$out"
echo "${png##*/} copied"
