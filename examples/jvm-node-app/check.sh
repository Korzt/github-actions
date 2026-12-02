#!/usr/bin/env bash
# Runs the same checks as jvm-node.yml on the sample app.
# Usage (from anywhere): bash examples/jvm-node-app/check.sh
# Targets Debian/Ubuntu (including CI containers) and Windows Git Bash/Cmder.
# Needs bash, Java 21, Node.js with npm, Python 3, and Docker (the backend's
# Testcontainers test starts a container; the image builds need it too).
set -euo pipefail
cd "$(dirname "$0")"

# Same default as jvm-node.yml's coverage-threshold.
THRESHOLD=70

step() { echo "==> $1"; }

# Absolute path first: when bash starts from cmd or Cmder, a bare `timeout`
# can resolve to Windows' unrelated TIMEOUT.EXE.
if [ -x /usr/bin/timeout ]; then
    timeout_cmd=/usr/bin/timeout
else
    timeout_cmd=timeout
fi

# Unique tags, so cleanup never removes an image this run didn't build.
backend_image="jvm-node-app-backend:check-$$"
frontend_image="jvm-node-app-frontend:check-$$"
built=()

cleanup() {
    rm -rf backend/build backend/.gradle frontend/node_modules
    for image in "${built[@]}"; do
        "$timeout_cmd" 10 docker rmi "$image" >/dev/null 2>&1 || true
    done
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
        if "$candidate" -c 'import xml.etree.ElementTree' >/dev/null 2>&1; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}
if ! py=$(find_python); then
    echo "::error::no working Python 3 found (tried: ${PYTHON:-python3 python py})" >&2
    exit 1
fi

step "Backend: gradlew test jacocoTestReport"
(cd backend && chmod +x gradlew && ./gradlew --no-daemon test jacocoTestReport)

step "Backend: line coverage (${THRESHOLD}%)"
# Same calculation as jvm-node.yml: the report-level LINE counter.
REPORT=backend/build/reports/jacoco/test/jacocoTestReport.xml THRESHOLD=$THRESHOLD "$py" - <<'EOF'
import os, sys
import xml.etree.ElementTree as ET
counter = next(c for c in ET.parse(os.environ["REPORT"]).getroot().findall("counter") if c.get("type") == "LINE")
missed, covered = int(counter.get("missed")), int(counter.get("covered"))
pct = 100.0 * covered / (missed + covered)
threshold = float(os.environ["THRESHOLD"])
print(f"Line coverage {pct:.1f}% ({covered}/{missed + covered} lines, threshold {threshold:g}%)")
sys.exit(0 if pct >= threshold else 1)
EOF

step "Frontend: npm ci, npm test"
(cd frontend && npm ci --no-audit --no-fund && npm test)

if ! command -v docker >/dev/null 2>&1; then
    echo "==> Docker builds skipped (docker not found)"
else
    build_secs=${DOCKER_BUILD_TIMEOUT:-600}
    for pair in "$backend_image=backend" "$frontend_image=frontend"; do
        image=${pair%%=*}
        dir=${pair#*=}
        step "Docker build: $dir (${build_secs}s limit)"
        "$timeout_cmd" --kill-after=10 "$build_secs" docker build --progress=plain -t "$image" "$dir"
        built+=("$image")
    done
fi

echo "All checks passed"
