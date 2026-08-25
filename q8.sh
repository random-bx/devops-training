#!/bin/bash

path=$(find /etc -name "conf.d" -type d 2>/dev/null | head -1)

echo "$path" | sed 's/\//./g'
