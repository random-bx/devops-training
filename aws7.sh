#!/bin/bash

INPUT="users.csv"
LOG="provision_iam.log"
ERROR="errors.log"
CLEAN="users_clean.csv"

> "$LOG"
> "$ERROR"

sed 's/\r//g; s/[[:space:]]*$//' "$INPUT" > "$CLEAN"

total=$(awk 'NR>1 && NF {count++} END {print count+0}' "$CLEAN")

echo "Processing $total users..."
echo "Processing $total users..." >> "$LOG"

echo
echo "Validation Summary"
echo "------------------"

valid=0
rejected=0

while IFS=',' read -r username department access
do
    username=$(echo "$username" | xargs)
    department=$(echo "$department" | xargs)
    access=$(echo "$access" | xargs | tr -d ';')

    [ "$username" = "username" ] && continue
    [ -z "$username" ] && continue

    if ! echo "$username" | grep -Eq '^[a-z]+\.[a-z]+$'; then
        echo "REJECTED: $username | invalid username"
        echo "REJECTED: $username | invalid username" >> "$LOG"
        rejected=$((rejected+1))
        continue
    fi

    if [ -z "$department" ]; then
        echo "REJECTED: $username | department is empty"
        echo "REJECTED: $username | department is empty" >> "$LOG"
        rejected=$((rejected+1))
        continue
    fi

    if ! echo "$access" | grep -Eq '^(readonly|poweruser|admin)$'; then
        echo "REJECTED: $username | invalid access level"
        echo "REJECTED: $username | invalid access level" >> "$LOG"
        rejected=$((rejected+1))
        continue
    fi

    echo "VALID: $username | $department | $access"
    echo "VALID: $username | $department | $access" >> "$LOG"
    valid=$((valid+1))

done < <(awk 'NR>1 {print $1","$2","$3}' "$CLEAN")

echo
echo "Creating IAM users..."
echo

success=0
failures=0

while IFS=',' read -r username department access
do
    username=$(echo "$username" | xargs)
    department=$(echo "$department" | xargs)
    access=$(echo "$access" | xargs | tr -d ';')

    [ "$username" = "username" ] && continue
    [ -z "$username" ] && continue

    if ! echo "$username" | grep -Eq '^[a-z]+\.[a-z]+$'; then
        continue
    fi

    if [ -z "$department" ]; then
        continue
    fi

    if ! echo "$access" | grep -Eq '^(readonly|poweruser|admin)$'; then
        continue
    fi

    aws iam get-user --user-name "$username" >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        echo "SKIPPED: already exists - $username"
        echo "SKIPPED: already exists | $username" >> "$LOG"
        continue
    fi

    aws iam create-user --user-name "$username" >/dev/null 2>>"$ERROR"
    if [ $? -ne 0 ]; then
        echo "FAILED: $username | user creation"
        echo "FAILED: $username | user creation" >> "$LOG"
        failures=$((failures+1))
        continue
    fi

    if [ "$access" = "readonly" ]; then
        policy="arn:aws:iam::aws:policy/ReadOnlyAccess"

    elif [ "$access" = "poweruser" ]; then
        policy="arn:aws:iam::aws:policy/PowerUserAccess"

    else
        policy_name="${username}-AdminPolicy"
        policy_file="${username}-policy.json"

        cat > "$policy_file" <<EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "s3:GetObject",
                "s3:PutObject",
                "s3:DeleteObject",
                "s3:ListBucket"
            ],
            "Resource": [
                "arn:aws:s3:::${department}-bucket",
                "arn:aws:s3:::${department}-bucket/*"
            ]
        }
    ]
}
EOF

        aws iam create-policy \
            --policy-name "$policy_name" \
            --policy-document "file://$policy_file" \
            >/dev/null 2>>"$ERROR"

        if [ $? -ne 0 ]; then
            echo "FAILED: $username | custom policy creation"
            echo "FAILED: $username | custom policy creation" >> "$LOG"
            failures=$((failures+1))
            continue
        fi

        policy=$(aws iam list-policies \
            --scope Local \
            --query "Policies[?PolicyName=='$policy_name'].Arn" \
            --output text 2>>"$ERROR")

        if [ $? -ne 0 ]; then
            echo "FAILED: $username | policy ARN lookup"
            echo "FAILED: $username | policy ARN lookup" >> "$LOG"
            failures=$((failures+1))
            continue
        fi
    fi

    aws iam attach-user-policy \
        --user-name "$username" \
        --policy-arn "$policy" \
        >/dev/null 2>>"$ERROR"

    if [ $? -ne 0 ]; then
        echo "FAILED: $username | policy attachment"
        echo "FAILED: $username | policy attachment" >> "$LOG"
        failures=$((failures+1))
        continue
    fi

    echo "SUCCESS: $username | $policy" >> "$LOG"
    echo "Created: $username | Policy: $policy"

    success=$((success+1))

done < <(awk 'NR>1 {print $1","$2","$3}' "$CLEAN")

echo
echo "Final Report"
echo "============"
echo "Total users processed: $total"
echo "Valid users: $valid"
echo "Rejected users: $rejected"
echo "Successful creations: $success"
echo "Failures: $failures"

echo
echo "Username              | Policy"
echo "----------------------|-----------------------------------------------"

awk -F' \| ' '/^SUCCESS:/ {
    split($2,a," ");
    printf "%-21s | %s\n", a[1], $3
}' "$LOG"
