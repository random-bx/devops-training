
#!/bin/bash

read -p "Enter first number: " a
read -p "Enter second number: " b

if [[ $a -gt $b ]] && [[ $a -ne $b ]]; then
    echo "$a is greater"
elif [[ $b -gt $a ]] || [[ $a -eq $b ]]; then
    echo "$b is greater or both are equal"
fi
