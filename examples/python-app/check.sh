#!/usr/bin/env bash
# Runs the same checks as python.yml on the sample app.
# Usage (from anywhere): bash examples/python-app/check.sh
# Targets Debian/Ubuntu (including CI containers) and Windows Git Bash/Cmder.
# Needs bash, coreutils and Python 3 with venv (Debian/Ubuntu: python3-venv);
# the Docker build runs only when a docker CLI is available.
set -euo pipefail
cd "$(dirname "$0")"

# Tool pins: same as python.yml (scripts/check-pins.sh checks they match).
RUFF_VERSION=0.17.6
PYTEST_COV_VERSION=7.1.0

step() { echo "==> $1"; }

# Absolute path first: when bash starts from cmd or Cmder, a bare `timeout`
# can resolve to Windows' unrelated TIMEOUT.EXE.
if [ -x /usr/bin/timeout ]; then
    timeout_cmd=/usr/bin/timeout
else
    timeout_cmd=timeout
fi

tmpdir=$(mktemp -d)
# Unique tag, so cleanup never removes an image this run didn't build.
image="python-app:check-$$"
built=0

# Remove test leftovers and this run's image, even when a step fails.
cleanup() {
    rm -rf .coverage .pytest_cache .ruff_cache __pycache__
    if [ "$built" -eq 1 ]; then
        "$timeout_cmd" 10 docker rmi "$image" >/dev/null 2>&1 || true
    fi
    rm -rf "$tmpdir"
}
trap cleanup EXIT

# First interpreter that actually runs. On Windows, `python3` is often the
# Microsoft Store stub, which exists on PATH but fails. Override with PYTHON=.
find_python() {
    local candidate candidates=(python3 python py)
    if [ -n "${PYTHON:-}" ]; then
        candidates=("$PYTHON")
    fi
    for candidate in "${candidates[@]}"; do
        if "$candidate" -c 'import venv' >/dev/null 2>&1; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

# Install into a throwaway venv: Debian 12 and Ubuntu 23.04+ refuse
# system-wide pip installs (externally-managed-environment).
step "Install"
if ! base_python=$(find_python); then
    echo "::error::no working Python 3 found (tried: ${PYTHON:-python3 python py})" >&2
    exit 1
fi
if ! "$base_python" -m venv "$tmpdir/venv"; then
    echo "::error::could not create a venv; on Debian/Ubuntu: apt-get install python3-venv" >&2
    exit 1
fi
# Windows venvs put the interpreter in Scripts/, everything else in bin/.
if [ -x "$tmpdir/venv/bin/python" ]; then
    py="$tmpdir/venv/bin/python"
else
    py="$tmpdir/venv/Scripts/python.exe"
fi
"$py" -m pip install --quiet --disable-pip-version-check \
    -r requirements.txt "ruff==$RUFF_VERSION" pytest "pytest-cov==$PYTEST_COV_VERSION"

step "Lint"
"$py" -m ruff check .

step "Format"
"$py" -m ruff format --check .

step "Test + coverage (70%)"
"$py" -m pytest --cov=. --cov-report=term --cov-fail-under=70

if ! command -v docker >/dev/null 2>&1; then
    echo "==> Docker build skipped (docker not found)"
else
    # Time limit so a stuck engine fails the run instead of hanging it.
    # timeout forwards Ctrl+C/SIGTERM to the build. Override with
    # DOCKER_BUILD_TIMEOUT=<seconds>.
    build_secs=${DOCKER_BUILD_TIMEOUT:-600}
    step "Docker build (${build_secs}s limit)"
    build_status=0
    "$timeout_cmd" --kill-after=10 "$build_secs" \
        docker build --progress=plain -t "$image" . || build_status=$?
    if [ "$build_status" -ne 0 ]; then
        if [ "$build_status" -eq 124 ]; then
            echo "::error::docker build timed out after ${build_secs}s" >&2
        else
            echo "::error::docker build failed (exit $build_status)" >&2
        fi
        echo "    DOCKER_HOST: ${DOCKER_HOST:-<unset>}" >&2
        exit 1
    fi
    built=1
fi

echo "All checks passed"
