# jvm-node: epics

Source: [spec.md](spec.md). Status: In progress, 2026-12-02. E1–E3 done locally (commit on
`jvm-node`); E2's CI check and E4 need a push.

Work on a branch (`jvm-node`). Nothing is pushed, tagged or released without review.

## E1. Workflow (spec §1)

- E1.1 `jvm-node.yml`: backend job with the coverage gate, frontend job, images job.
- E1.2 actionlint (+ shellcheck) green via `scripts/lint-workflows.sh`.

**Acceptance**
- [x] actionlint green (4 workflows, shellcheck included)
- [x] Inputs and outputs as in the spec

## E2. Sample app and fixture (spec §2)

- E2.1 `examples/jvm-node-app` (backend with a Testcontainers test, frontend with Vitest,
  Dockerfiles) and `check.sh`.
- E2.2 Coverage fixture: the sample at `coverage-threshold: 100`, no frontend.
- E2.3 Self-test jobs and assertions.

**Acceptance**
- [x] `bash examples/jvm-node-app/check.sh` passes locally (59 s: 80.0% line coverage,
      Testcontainers test, Vitest, both images)
- [x] The workflow's coverage step, run locally on the report: pass at 70, fail at 100,
      clear error when the report is missing
- [ ] Self-test green on the PR (needs a push)

## E3. Scripts and README (spec §3)

**Acceptance**
- [x] `check-readme.sh` covers both workflows and fails on an undocumented input (9
      errors before the README section, 0 after)
- [x] README section for `jvm-node.yml`

## E3b. Maven Central rate limits (found on `main`)

PR #5 merged (`9c77a64`); its PR self-test was green. The first `main` run failed one job,
`jvm-node-app / backend`: Maven Central answered `429 Too Many Requests` for the JUnit and
Testcontainers BOMs (cold Gradle cache on `main`). `jvm-low-coverage / backend` resolved the
same dependencies in the same run, so it was transient; but GitHub's runners share IPs, so
consumers would hit it too.

- Fix: the Gradle step retries only when its log shows a 429 (3 attempts, 30 s and 60 s
  backoff). Tested with a fake `gradlew` under `bash -eo pipefail`: 429-then-ok passes after
  one retry; a test failure fails at once; persistent 429 fails after 3 attempts.

## E4. Release (spec §4)

**Acceptance (needs pushes: review first)**
- [ ] Merged to `main`, self-test green
- [ ] `v1.1.0` and `v1` on the merge commit
- [ ] `release-smoke` green against `@v1`, both workflows
- [ ] Consumers row for `eu-cup-manager` once its CI is green
