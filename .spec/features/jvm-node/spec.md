# jvm-node: spec

Status: In progress, 2026-12-02. Branch `jvm-node`. Nothing pushed, tagged or released
without review. Progress: [epics.md](epics.md).

## Context

`eu-cup-manager` (Spring Boot backend, React/Vite frontend, both with Dockerfiles) is the
first consumer. Its showcase-upgrade spec (§8, epic E7) adopts a shared JVM + Node workflow,
per the portfolio rule: generic CI lives here, app-specific jobs (Helm chart checks, kind
deploy) stay in the consumer. This spec covers only this repo's side.

## What the consumer needs (checked 2026-12-02)

| Consumer fact | Workflow consequence |
|---|---|
| `backend/`: Gradle 8.9 wrapper, Java 21, JaCoCo plugin; `./gradlew test` runs unit + Testcontainers tests (`postgres:16-alpine`) | Java via `setup-java`; Docker on the runner (ubuntu-latest has it); report path is an input |
| Coverage gate today is `jacocoTestCoverageVerification` (line ≥ 73%) inside `./gradlew check` | The workflow gates on its own threshold from the XML report, like `python.yml` does with pytest-cov, so the gate has an output and a fixture |
| `frontend/`: npm with `package-lock.json`; `npm test` = `vitest run` | `npm ci` then a test command input |
| A `Dockerfile` in each of `backend/` and `frontend/` | Two images, one job |
| Default branch `master` | The existing push rule (default branch, `:<branch>` tag) applies unchanged |

## Changes

### 1. `jvm-node.yml` (new reusable workflow)

Inputs (defaults suit a `backend/` + `frontend/` layout):

| Input | Type | Default |
|---|---|---|
| `java-version` | string | `"21"` |
| `node-version` | string | `"20"` |
| `backend-directory` | string | `"backend"` |
| `frontend-directory` | string | `"frontend"`; empty skips the frontend job and image |
| `gradle-tasks` | string | `"test jacocoTestReport"` |
| `jacoco-report` | string | `"build/reports/jacoco/test/jacocoTestReport.xml"` (relative to the backend) |
| `frontend-test-command` | string | `"npm test"` |
| `coverage-threshold` | number | `70` (line coverage, percent) |
| `publish-images` | boolean | `false` |
| `fail-on-gate` | boolean | `true` |

Outputs: `coverage`, `coverage-passed`, `images-pushed`.

Jobs:
- **backend:** checkout, `setup-java` (Temurin, Gradle cache keyed on the backend's Gradle
  files), `./gradlew <gradle-tasks>` (a failing test always fails the job), then the line
  coverage from the JaCoCo XML report's top-level `LINE` counter, and the gate.
- **frontend:** checkout, `setup-node` (npm cache keyed on the lockfile), `npm ci`, the test
  command. Skipped when `frontend-directory` is empty.
- **images:** after both; when `publish-images`. Builds `<backend>/Dockerfile` and
  `<frontend>/Dockerfile` as `ghcr.io/<owner>/<repo>/backend` and `.../frontend`, tags
  `:<default-branch>` and `:sha-<7>`; pushes only on a push to the default branch (same rule
  and tag scheme as `python.yml`).

No permissions block, no tool pins of its own: Gradle comes from the consumer's wrapper,
JaCoCo from the consumer's build. Action majors as in `python.yml`.

### 2. Self-test

- `examples/jvm-node-app`: a tiny backend (JDK HTTP server; Gradle wrapper; JaCoCo; one
  Testcontainers test, so Docker on the runner is proven) and a tiny frontend (one module,
  Vitest; nginx Dockerfile). Runs `jvm-node.yml` with `publish-images: true`; asserts the
  gate passed and the push rule (as `sample-app` does).
- `jvm-low-coverage` (self-test job, no separate project): the same sample with
  `coverage-threshold: 100` (its `main()` is untested, 80% line coverage),
  `frontend-directory: ""`, `fail-on-gate: false`; asserts `coverage-passed == 'false'`, a
  numeric `coverage`, and `images-pushed == 'false'`. Also exercises the frontend skip.
- `examples/jvm-node-app/check.sh`: the same steps locally.

### 3. Scripts and README

- `check-readme.sh` checks every reusable workflow (`on: workflow_call`), not only
  `python.yml`.
- README: a `jvm-node.yml` section (usage, inputs, outputs, what a consumer provides,
  behaviour notes), and the consumers table gains `eu-cup-manager` once it's green.

### 4. Release

Adding a workflow is a minor release: `v1.1.0`, `v1` moved to it. `release-smoke.yml`
gains a `jvm-node.yml@v1` job.

## Out of scope

- Lint for Java/TypeScript (no shared config yet; the consumer has none)
- Sharing built images with consumer jobs (consumers build their own for kind)
- Gradle/Node version matrices
