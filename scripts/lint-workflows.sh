#!/usr/bin/env bash
# Lints every workflow in .github/workflows with actionlint, including
# shellcheck on `run:` blocks. Self-test runs this same script.
# Usage (from anywhere): bash scripts/lint-workflows.sh [actionlint flags, e.g. -verbose]
# Needs a docker CLI; the image bundles actionlint and shellcheck.
set -euo pipefail
cd "$(dirname "$0")/.."

ACTIONLINT_VERSION=1.7.12

# On Windows Git Bash: `pwd -W` gives D:/... (which docker accepts), and
# MSYS_NO_PATHCONV stops /repo being rewritten into a Windows path.
host_dir=$(pwd -W 2>/dev/null || pwd)
MSYS_NO_PATHCONV=1 docker run --rm -v "$host_dir:/repo" --workdir /repo \
    "rhysd/actionlint:$ACTIONLINT_VERSION" -color "$@"
