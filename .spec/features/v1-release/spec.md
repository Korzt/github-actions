# v1 release: spec

Status: In progress, 2026-12-01. §1–§4 and the smoke workflow from §5 merged (#1, #2);
self-test green on `main` at `23e1574`. `v1.0.0` and `v1` tagged on `23e1574` and pushed.
`release-smoke` green against `@v1`: v1 is released. Consumer row pending.

## Context

`bone-edge-analysis` is the first consumer of this repo's reusable `python.yml`, and its
showcase-upgrade spec (epic E0) needs a release first:

- `python.yml` callable as `korzt/github-actions/.github/workflows/python.yml@v1`
- the self-test green on `main`
- a consumers table in the README
- an answer to the branch question: the image is pushed only from `refs/heads/main`, and
  the consumer's default branch is `master`

This spec covers only what this repo needs for that. Consumer-side work stays in
`bone-edge-analysis/.spec/features/showcase-upgrade/`.

## Current state (checked 2026-12-01, `origin/main` at `18b4e21`)

| Area | State | Gap |
|---|---|---|
| Tags | None | No `v1`, so `@v1` doesn't resolve |
| `python.yml` | `lint`, `test` (coverage gate, outputs), `image` (build; push on `main` only) | Push branch and the `:main` tag are hard-coded (`python.yml:104`, `:108`) |
| Tool versions | `pip install ruff` and `pip install pytest pytest-cov`, unpinned | A new ruff release can fail every consumer's lint without any change on their side. (Unpinned `pytest` is fine: it's a no-op when the consumer already installed its own.) |
| Action versions | `actions/checkout@v5`, `actions/setup-python@v6` (major tags) | Acceptable for v1; SHA pinning is optional |
| Self-test | `sample-app` (all jobs, publishes image) and `low-coverage` (asserts the coverage gate fails) | Can't see from a clone whether it's green. No fixture proves the lint gate fails |
| Examples | `python-app` (stdlib HTTP service, Dockerfile, `check.sh`), `low-coverage` | Fine |
| README | Two lines | No usage, inputs/outputs, consumer requirements, versioning or consumers table |
| `LICENSE`, `.gitignore` | Present (MIT, Python ignores) | Fine |

## Changes

### 1. Release branch (depends on Open question 1)

Decided 2026-12-01: `bone-edge-analysis` stays on `master`, so this repo must change
before `v1`. Option A is out. **Chosen: Option B, with the moving tag named after the
default branch** (`:main` here, `:master` for `bone-edge-analysis`). Open questions 1–2.

- ~~**Option A: consumer renames to `main`.** No change here.~~ Rejected.
- **Option B: push from the caller's default branch.** Replace the condition at
  `python.yml:108` with
  `github.ref == format('refs/heads/{0}', github.event.repository.default_branch)`.
  It needs no new input and works for `main` and `master`. The moving tag `:main` should
  then become a neutral name (e.g. `:latest` or the branch name), which is a breaking change
  for consumers, so it has to go in before `v1`. A branch-name tag gives
  `bone-edge-analysis` `:master` while it stays on `master`; its showcase-upgrade spec
  (§4.1 and the image acceptance criterion) uses `:main` and must change in the same
  decision.
- **Option C: add a `release-branch` input** (default `main`). The spec named this one, but
  Option B does the same job without an input.

Whichever is chosen, it lands before the `v1` tag.

### 2. Pin tool versions

1. Pin `ruff` and `pytest-cov` inline in `python.yml`, in one workflow-level `env:` block.
   A constraints file in this repo won't work: the reusable workflow checks out the
   caller's repo, so the file isn't there.
2. Don't pin `pytest`. Consumers pin their own (`bone-edge-analysis` uses 8.1.1), and a
   template pin would replace it. Choose a `pytest-cov` release that accepts pytest 8.1
   without upgrading it.
3. Use the same `ruff` and `pytest-cov` pins in `examples/python-app/check.sh`, so the
   local check matches CI, with a script that fails when the two disagree.
4. Treat changing a pin as a minor release: lint rules can tighten.

Why: consumers pin `@v1` for stability. With an unpinned ruff that stability isn't real.

### 3. Self-test: prove the lint gate

1. Add `examples/lint-failure/`: format-clean code with exactly one `ruff check`
   violation (e.g. `F401`), plus a passing test with full coverage, so it fails only the
   lint gate.
2. Extend the existing `fail-on-gate` input to cover lint as well as coverage (not a
   breaking change before `v1`), and give it a `description`, which it lacks today. Run
   the ruff steps with `continue-on-error`, add a `lint-passed` output from their
   outcomes, and enforce it the same way as the coverage gate.
3. Add `assert-lint-fails` to `self-test.yml`, the same shape as `assert-low-coverage-fails`.
4. Exclude the fixture from the repo's own lint, if a root-level lint is ever added.

This makes "every gate is proven to fail" true for the template itself, not only in a
consumer's throwaway PR.

### 4. README

1. One-line purpose, and a self-test badge.
2. **Usage:** a minimal caller block, including the `permissions` it needs
   (`contents: read`, plus `packages: write` only with `publish-image`).
3. **Inputs and outputs:** a table with types and defaults (`python-version`,
   `working-directory`, `install-command`, `coverage-threshold`, `publish-image`,
   `fail-on-gate`, plus anything added above; outputs `coverage`, `coverage-passed`).
4. **What a consumer must provide:** `requirements.txt` (or a custom `install-command`),
   tests that pytest discovers, a `Dockerfile` at `working-directory` if publishing, and
   ruff/coverage config in the consumer's own `pyproject.toml` (for example excludes and
   `omit`). The template stays generic.
5. **Behaviour notes:**
   - coverage runs `--cov=.`, so consumers `omit` tests and vendored code themselves
   - the image is built on every run but pushed only from the release branch (§1)
   - the built image isn't shared with later jobs, so a consumer's smoke test must build
     from source (`docker compose up --build`)
6. **Running locally:** `bash examples/python-app/check.sh`.
7. **Versioning:** semver tags `v1.x.y` plus a moving major tag `v1`. Breaking changes need
   `v2`. List what counts as breaking: removing or renaming an input or output, changing a
   default, changing image tags, changing the push rule.
8. **Consumers:** a table (repo, what it uses, link to its CI). The first row is
   `bone-edge-analysis`, added once its caller is merged.

### 5. Release

1. All of the above merged to `main`; self-test green on `main`.
2. Tag `v1.0.0` and the moving tag `v1` on the same commit.
3. Optionally create a GitHub Release with short notes (inputs, outputs, push rule).
4. Write down how to move `v1` on later releases
   (`git tag -f v1 <sha> && git push -f origin v1`).

## Out of scope (log as follow-ups, don't do)

- Passing the built image to consumer jobs (artifact or registry push on PRs)
- Pinning actions to SHAs, Dependabot for actions
- Build caching (buildx, layer cache)
- Matrix Python versions, other languages

## Acceptance criteria

- [x] Push rule changed (Option B or C) so a `master` default branch pushes the image
- [x] `ruff` and `pytest-cov` pinned in `python.yml` and `check.sh`; `pytest` left to
      consumers
- [x] Self-test proves both gates fail: coverage (existing) and lint (new)
- [x] Self-test green on `main`; run linked in the README via the badge
- [x] README covers usage, permissions, inputs/outputs, consumer requirements, behaviour
      notes, versioning and consumers
- [x] `v1.0.0` and `v1` tags pushed on the same commit
- [ ] `bone-edge-analysis` listed as a consumer (after its caller merges)

## Open questions (HUMAN)

1. ~~Release branch: B (caller's default branch) or C (input)?~~ **B**, decided
   2026-12-01. (Option A was rejected: `bone-edge-analysis` stays on `master`.)
2. ~~What should the moving image tag be called?~~ **The default branch's name**, decided
   2026-12-01. `bone-edge-analysis`'s image becomes `:master`, so its spec changes too.
3. ~~How to pin tools?~~ **Fixed pins in the workflow** (done in #1).
4. ~~Lint-failure self-test for v1?~~ **Yes** (done in #1).

## Order of work

1. Release branch (§1): it's the only change that would break consumers later
2. Pin tools (§2)
3. Lint-failure self-test (§3)
4. README (§4)
5. Release (§5)
6. After `bone-edge-analysis` merges its caller: add the consumers row (minor release not
   needed; README only)

Do this on a branch. Nothing is pushed or tagged without review.
