#!/bin/bash

user=$USER
home=$HOME

echo "Username: $user"

echo "Files owned by $user:"
find "$home" -maxdepth 3 -type f -user "$user" 2>/dev/null | head

session=$(loginctl list-sessions --no-legend | awk -v user="$user" '$3==user {print $1; exit}')

echo "Login information:"
loginctl show-session "$session" -p Name -p State -p Remote

