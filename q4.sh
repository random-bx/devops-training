#!/bin/bash

if [ ! -f data.txt ]; then
    touch data.txt
fi

mkdir -p temp

i=1

until [ $i -gt 5 ]
do
    touch temp/file$i
    i=$((i+1))
done
