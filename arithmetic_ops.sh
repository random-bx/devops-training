#!/bin/bash
str="Biswajit"
d=$(date)
read -p "Enter 2 numbers: " a b
echo "Sum: $((a + b))"
echo "Difference: $((a - b))"
echo "Product: $((a * b))"
echo "Quotient: $((a / b))"
echo "String: $str"
echo "Date: $d"

