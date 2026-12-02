#!/usr/bin/env bash
# Fails when an input or output of a reusable workflow (one with
# `workflow_call`) has no row in the README's inputs/outputs tables (a row
# starts with | `name` |).
# Usage (from anywhere): bash scripts/check-readme.sh
set -euo pipefail
cd "$(dirname "$0")/.."

readme=README.md
status=0
found=0

for workflow in .github/workflows/*.yml; do
    grep -q '^  workflow_call:' "$workflow" || continue
    found=1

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
        status=1
        continue
    fi

    while read -r kind name; do
        if grep -qF "| \`$name\` |" "$readme"; then
            echo "$(basename "$workflow") $kind $name: documented"
        else
            echo "::error::$kind '$name' in $workflow has no row in $readme"
            status=1
        fi
    done <<< "$names"
done

if [ "$found" -eq 0 ]; then
    echo "::error::no reusable workflows found"
    exit 1
fi

exit "$status"
