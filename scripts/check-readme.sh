#!/usr/bin/env bash
# Fails when an input or output of python.yml has no row in the README's
# inputs/outputs tables (a row starts with | `name` |).
# Usage (from anywhere): bash scripts/check-readme.sh
set -euo pipefail
cd "$(dirname "$0")/.."

workflow=.github/workflows/python.yml
readme=README.md
status=0

# Keys directly under on.workflow_call.inputs and .outputs (6-space indent).
# Stops at `jobs:`, so job-level outputs aren't picked up.
names=$(awk '
    /^jobs:/ { exit }
    /^[[:space:]]*$/ { next }
    {
        indent = match($0, /[^ ]/) - 1
        if ($0 ~ /^    inputs:/) { section = "input"; next }
        if ($0 ~ /^    outputs:/) { section = "output"; next }
        if (indent <= 4) { section = "" }
        if (section != "" && indent == 6 && $0 ~ /^      [A-Za-z0-9_-]+:/) {
            sub(/^ +/, ""); sub(/:.*/, "")
            print section " " $0
        }
    }
' "$workflow")

if [ -z "$names" ]; then
    echo "::error::found no inputs or outputs in $workflow"
    exit 1
fi

while read -r kind name; do
    if grep -qF "| \`$name\` |" "$readme"; then
        echo "$kind $name: documented"
    else
        echo "::error::$kind '$name' in $workflow has no row in $readme"
        status=1
    fi
done <<< "$names"

exit "$status"
