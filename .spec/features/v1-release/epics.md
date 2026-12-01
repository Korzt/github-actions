# v1 release: epics

Source: [spec.md](spec.md). Status: In progress, 2026-12-01. E0, E2, E3 merged (#1).
E1.1–E1.5 (Option B, branch-name tag), E4 and E5.3 (`release-smoke.yml`) merged (#2).
E5.1 done: self-test green on `main` at `23e1574`. E5.2 and E5.5 done: `v1.0.0` and `v1`
on `23e1574`, pushed; `release-smoke` green against `@v1`. v1 is released. E1.6 (consumer
spec) and E5.4 (optional) not done. E6 waits on the consumer.

Work on a branch (`v1-release`). Nothing is pushed, tagged or released without review.

## Review notes on the spec

Things found while turning the spec into epics. Each epic below already takes them into account.

1. **Pins can't live in a shared file.** A reusable workflow runs in the caller's checkout,
   so a `constraints.txt` in this repo isn't visible to consumers. The pins have to be
   inline in `python.yml`, and `check.sh` has to repeat them. That copy can drift, so E2
   adds a check that fails when the two disagree.
2. **Reuse `fail-on-gate` for lint (§3.2).** The input's name already says "gate" (it has
   no description yet), and nothing is released yet, so making it cover lint as well as
   coverage is not a breaking change. A separate `fail-on-lint` would add an input that
   nobody sets differently. Recommended: one input, plus a new `lint-passed` output.
3. **The lint fixture should fail one specific rule.** If it fails `ruff format --check`
   too, the self-test can't tell which check caught it. The fixture should be
   format-clean and fail only `ruff check` on one known rule (e.g. `F401` unused import).
4. **The push rule isn't tested today.** Nothing proves that a PR run does *not* push.
   E1 adds an `image-pushed` output (an addition, so not breaking) so the self-test can
   assert it.
5. **`@v1` is never called from outside before release.** The self-test uses the local
   path `./.github/workflows/python.yml`, so a broken ref or missing tag only shows up
   in a consumer. E5 adds a smoke workflow that calls the published `@v1`.
6. **The open questions block E1 only.** E1 has to merge before the tag, because it is the
   only change that would be breaking later. See "Order and dependencies" for what can
   start when.
7. **Don't pin pytest.** Today `pip install pytest` is a no-op when the consumer's
   requirements already installed it, so `bone-edge-analysis` keeps `pytest==8.1.1`.
   Pinning `pytest==X` in the template would silently replace every consumer's version.
   Pin `ruff` and `pytest-cov` only; pytest stays the consumer's choice (installed
   unpinned only if missing). Pick a `pytest-cov` release whose own pytest requirement
   doesn't force an upgrade on consumers (it must accept pytest 8.1).
8. **The moving image tag is shared with the consumer spec.** `bone-edge-analysis`'s spec
   uses `ghcr.io/korzt/bone-edge-analysis:main` in `compose.yaml` and in its acceptance
   criteria. If E1 names the tag after the branch and that repo stays on `master`, its
   tag becomes `:master` and both specs must change together (noted in that spec's Q1).

## Test strategy

The workflows are the product, so testing happens mostly in the self-test, plus a few
static checks that run locally and in CI.

| Layer | Tool | What it covers | Epic |
|---|---|---|---|
| Static | `actionlint` (job in `self-test.yml`) | Workflow syntax, expression types, shellcheck on `run:` blocks | E0 |
| Drift | `scripts/check-pins.sh` | `ruff` and `pytest-cov` pins in `python.yml` match `check.sh` | E2 |
| Drift | `scripts/check-readme.sh` | Every input and output in `python.yml` appears in the README table | E4 |
| Gate (positive) | `sample-app` job | Every job passes on a good app | existing |
| Gate (negative) | `assert-low-coverage-fails` | Coverage gate fails | existing |
| Gate (negative) | `assert-lint-fails` | Lint gate fails | E3 |
| Behaviour | `assert-push-rule` | Image pushed on default-branch push, not on PRs | E1 |
| Local parity | `check.sh` | Same checks and same pins as CI | E2 |
| Release | `release-smoke.yml` | `@v1` resolves and runs from a caller | E5 |

The drift scripts are plain bash with no dependencies, so they run in `check.sh`-style
environments (Git Bash, Ubuntu) and as self-test jobs.

---

## E0. Test harness: static checks

Small, independent, and it makes every later epic safer. Do this first (it is the only
epic everything else waits for; see "Order and dependencies").

**Stories**
- E0.1 Add an `actionlint` job to `self-test.yml` (official
  `rhysd/actionlint` download script or Docker image, pinned version).
- E0.2 Fix anything it reports in `python.yml` and `self-test.yml`.
- E0.3 Add `scripts/` with a README line on how to run the checks locally.

**Acceptance**
- [ ] `actionlint` job is green on the branch
- [ ] Running actionlint locally gives the same result

**Tests**: the job is the test. Check it once by adding a deliberate typo
(e.g. `${{ inputs.no-such-input }}`), seeing it fail, then removing it.

---

## E1. Release branch and push rule (spec §1)

**Required.** Option A was rejected on 2026-12-01: `bone-edge-analysis` stays on `master`,
so the push rule must change before `v1`. **Decided 2026-12-01:** Option B with the moving
tag named after the default branch, so it reads `:main` here and `:master` for
`bone-edge-analysis`.

**Cross-spec impact** (review note 8): with a branch-name tag, `bone-edge-analysis`'s image
is `:master`. Its spec now writes `<moving-tag>` (§1, §4.1, acceptance) until this is
decided. Keeping a fixed `:main` would need no consumer change, but a `:main` tag built
from `master` is misleading.

**Stories**
- E1.1 Replace `python.yml:108` with
  `github.event_name == 'push' && github.ref == format('refs/heads/{0}', github.event.repository.default_branch)`.
- E1.2 Replace the hard-coded `:main` (`python.yml:104`, `:113`) with the chosen moving tag.
- E1.3 Move the condition into a step that writes `push=true|false` to `GITHUB_OUTPUT`,
  use it for the push step, and expose it as a workflow output `image-pushed`.
- E1.4 Add `assert-push-rule` to `self-test.yml`, which needs `sample-app` and checks:
  - `pull_request` run: `image-pushed == 'false'`
  - `push` to `main`: `image-pushed == 'true'`
- E1.5 Record the decision in the spec (Open questions 1 and 2) and in the README
  behaviour notes (E4).
- E1.6 Once the tag name is decided, replace `<moving-tag>` in `bone-edge-analysis`'s
  showcase-upgrade spec and epics (§1, §4.1, image acceptance criterion).

**Acceptance**
- [ ] PR run of the self-test: image built, not pushed, assertion green
- [x] Push to `main` after merge: image pushed with the moving tag and `sha-<7>`
- [ ] The decision is written down in both specs, including the consumer's image tag

**Tests**: `assert-push-rule` (both event types). The `master` case can't run in this
repo; it is covered by the expression and by `bone-edge-analysis`'s first run on
`master`, which is listed in that repo's spec.

---

## E2. Pin tool versions (spec §2)

**Decision** (Open question 3). Recommended: fixed pins in the workflow, not an input.
An input invites consumers to override it, and a pin change is meant to be a deliberate
minor release (§2.3). An input can still be added in a later minor release without breaking
anyone.

**Stories**
- E2.1 Pin `ruff==X` and `pytest-cov==Z` in `python.yml` (current releases at the time
  of work; one `env:` block at workflow level, so there is a single place to edit).
  Leave `pytest` unpinned, so a consumer's own pin wins (review note 7). Check that
  `pytest-cov==Z` accepts pytest 8.1 without upgrading it.
- E2.2 Use the same `ruff` and `pytest-cov` pins in `examples/python-app/check.sh`.
- E2.3 Run the examples against the pinned ruff; fix any new findings in the examples
  (not in the fixtures that are meant to fail).
- E2.4 Add `scripts/check-pins.sh`: pull the pins out of both files, fail with a diff if
  they differ, and run it as a self-test job.
- E2.5 README versioning section: "changing a pin is a minor release" (E4).

**Acceptance**
- [x] `ruff` and `pytest-cov` pinned in `python.yml` and `check.sh`; `pytest` left unpinned
- [ ] A consumer that pins its own pytest (e.g. `bone-edge-analysis`, 8.1.1) keeps that
      version in the test job log
- [ ] `check-pins.sh` is green, and fails when either file is edited alone
- [ ] `bash examples/python-app/check.sh` passes locally

**Tests**: `check-pins.sh` in CI. Check it once by bumping one pin on one side only.

---

## E3. Lint-gate self-test (spec §3)

**Decision** (Open question 4). Recommended: in v1. It is small and follows the coverage
test's pattern, and the `lint-passed` output is easier to add before v1 than after.

**Stories**
- E3.1 `examples/lint-failure/`: `app.py` with one `F401` violation, format-clean;
  `test_app.py` that passes with full coverage; empty or minimal `requirements.txt`.
- E3.2 `python.yml` lint job: run `ruff check` and `ruff format --check` with
  `continue-on-error`, write `lint-passed` from both outcomes, then an "Enforce lint gate"
  step that fails when `fail-on-gate && lint-passed != 'true'` (same shape as the
  coverage gate). Expose `lint-passed` as a workflow output.
- E3.3 Add a `description` to `fail-on-gate` (it has none today) saying it covers lint and
  coverage.
- E3.4 `self-test.yml`: `lint-failure` job (`fail-on-gate: false`) and
  `assert-lint-fails`, which checks `lint-passed == 'false'` and that `coverage-passed`
  is `'true'` (proving that only lint caught it).
- E3.5 Extend `sample-app`'s assertions: `lint-passed == 'true'` (a positive case, so the
  output can't be stuck at `false`).
- E3.6 Add `examples/lint-failure` to `extend-exclude` in a root `pyproject.toml` *if* a
  root-level lint is ever added. Note it in the fixture's README until then.

**Acceptance**
- [x] `assert-lint-fails` green; `lint-passed` true for `sample-app`, false for the fixture
- [x] With `fail-on-gate: true` (default), a lint failure still fails the job, which the
      `sample-app` path proves by not regressing
- [x] `low-coverage` still passes lint (otherwise its coverage assertion is muddied)

**Tests**: `assert-lint-fails`, plus the positive check on `sample-app`. Check
`low-coverage`'s `lint-passed` too, so each fixture fails exactly one gate.

---

## E4. README (spec §4)

Can be drafted in parallel, but finalised after E1–E3, because it documents their results.

**Stories**
- E4.1 Purpose line and self-test badge.
- E4.2 Usage: minimal caller, with `permissions` (`contents: read`; `packages: write`
  only with `publish-image`).
- E4.3 Inputs/outputs table: name, type, default, description. Includes `lint-passed`
  and `image-pushed`.
- E4.4 Consumer requirements (spec §4.4).
- E4.5 Behaviour notes (spec §4.5), including the push rule from E1.
- E4.6 Running locally: `check.sh` and the `scripts/` checks.
- E4.7 Versioning: semver, moving `v1`, what counts as breaking, pin changes are minor,
  and how to move `v1` (spec §5.4).
- E4.8 Consumers table, with the header and an empty row or "none yet" until
  `bone-edge-analysis` merges.
- E4.9 `scripts/check-readme.sh`: every `inputs.*` and `outputs.*` key in `python.yml`
  appears in the README table. Run it as a self-test job.

**Acceptance**
- [x] Every item in spec §4 is covered
- [ ] `check-readme.sh` green, and fails when an input is added without docs
- [x] The usage block runs green against `@v1` (proven in E5)

**Tests**: `check-readme.sh`. The usage block is proven by E5's smoke run, which is the
README snippet verbatim plus one line, `working-directory: examples/python-app`.

---

## E5. Release (spec §5)

**Stories**
- E5.1 Merge the branch after review; confirm the self-test is green on `main`
  (`gh run list --workflow self-test.yml --branch main`).
- E5.2 Tag `v1.0.0` and `v1` on the same commit; push both. **Needs explicit approval.**
- E5.3 Add `.github/workflows/release-smoke.yml` (`workflow_dispatch`) that calls
  `korzt/github-actions/.github/workflows/python.yml@v1` on `examples/python-app`
  with `publish-image: false`. The job is the README's usage snippet verbatim, plus only
  `working-directory: examples/python-app` (and `publish-image: false` if the snippet
  sets it), so any other difference means the README is wrong. Run it once after tagging.
  (Add it in the release PR; it can only pass after the tag exists.)
- E5.4 Optional: GitHub Release with short notes (inputs, outputs, push rule, pins).
- E5.5 Verify: `git rev-parse v1^{commit}` equals `git rev-parse v1.0.0^{commit}`.

**Acceptance**
- [x] Both tags on the same commit, on `origin`
- [x] `release-smoke` green against `@v1`
- [x] Badge in the README shows green

**Tests**: `release-smoke.yml` and the tag check in E5.5.

---

## E6. Consumers row (spec, Order of work step 6)

After `bone-edge-analysis` merges its caller. README only, so no release or tag move is needed.

**Stories**
- E6.1 Add the row: `bone-edge-analysis`, the inputs it uses, link to its CI run.
- E6.2 Tick the last acceptance item in the spec.

**Tests**: none needed (docs only). `check-readme.sh` still passes.

---

## Order and dependencies

```
E0 ──► E2 ──► E3 ──┐
  │                ├──► E4 (finalise) ──► E5 ──► (consumer merges) ──► E6
  └──► E1* ────────┘
* E1 blocked on Open questions 1-2
E4 (draft) can run alongside everything from the start.
```

- **Start now:** E0, and the E4 draft.
- **After E0:** E2, and E1 once Open questions 1–2 are answered. actionlint is in place
  before any workflow edits.
- **E3 after E2:** the fixture is written against the pinned ruff (so "fails exactly one
  rule" holds), and both epics edit the lint job, so doing them in sequence avoids
  conflicts. E3 also needs Open question 4 to be "yes" (recommended).
- **E4 finalised** after E1–E3, because it documents their inputs and outputs.

## Follow-ups (out of scope, from the spec)

- Sharing the built image with consumer jobs
- SHA-pinning actions, Dependabot for actions
- Build caching
- Matrix Python versions, other languages
