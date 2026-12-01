#!/usr/bin/env bash
# Fails when the tool pins in python.yml and check.sh disagree, or when
# either file installs a tool without its pin.
# Usage (from anywhere): bash scripts/check-pins.sh
set -euo pipefail
cd "$(dirname "$0")/.."

workflow=.github/workflows/python.yml
script=examples/python-app/check.sh
status=0

fail() {
    echo "::error::$1"
    status=1
}

# name=package pairs: the variable each file defines, and the package it pins.
for pair in RUFF_VERSION=ruff PYTEST_COV_VERSION=pytest-cov; do
    name=${pair%%=*}
    package=${pair#*=}

    # python.yml defines `  NAME: "x.y.z"`, check.sh defines `NAME=x.y.z`.
    in_workflow=$(sed -nE "s/^[[:space:]]*$name:[[:space:]]*\"?([^\"[:space:]]+)\"?.*/\1/p" "$workflow")
    in_script=$(sed -nE "s/^$name=\"?([^\"[:space:]]+)\"?.*/\1/p" "$script")

    if [ -z "$in_workflow" ] || [ -z "$in_script" ]; then
        fail "$name not defined (python.yml: '$in_workflow', check.sh: '$in_script')"
    elif [ "$in_workflow" != "$in_script" ]; then
        fail "$name differs: python.yml has $in_workflow, check.sh has $in_script"
    else
        echo "$name $in_workflow: same in both files"
    fi

    # The pin only counts if the install actually uses it.
    for file in "$workflow" "$script"; do
        if ! grep -qF "$package==\$$name" "$file"; then
            fail "$file does not install $package==\$$name"
        fi
    done
done

exit "$status"
