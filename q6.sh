#!/bin/bash

folder=$1

if [ ! -d "$folder" ]; then
    echo "Folder does not exist"
    exit 1
fi

file=$(find "$folder" -type f -printf '%T@ %p\n' | sort -n | tail -1 | cut -d' ' -f2-)

echo "Latest file: $file"

cp "$file" "$file.copy"

word=$(tr -cs '[:alnum:]' '\n' < "$file" | sort | uniq -c | sort -nr | head -1)

echo "Most occurring word: $word"




