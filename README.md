# github-actions

[![Self-test](https://github.com/korzt/github-actions/actions/workflows/self-test.yml/badge.svg?branch=main)](https://github.com/korzt/github-actions/actions/workflows/self-test.yml?query=branch%3Amain)

Reusable GitHub Actions workflows shared across my personal repos. `python.yml` lints,
tests with a coverage gate, and optionally builds and publishes a Docker image for a
Python app.

## Usage

```yaml
name: CI

on:
  push:
  pull_request:

jobs:
  ci:
    uses: korzt/github-actions/.github/workflows/python.yml@v1
    permissions:
      contents: read
```

To build and publish the image, add `publish-image` and the `packages: write` permission
(only needed with `publish-image`):

```yaml
jobs:
  ci:
    uses: korzt/github-actions/.github/workflows/python.yml@v1
    with:
      publish-image: true
    permissions:
      contents: read
      packages: write
```

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `python-version` | string | `"3.12"` | Python version for `setup-python` |
| `working-directory` | string | `"."` | Directory holding the app, its tests and its `Dockerfile` |
| `install-command` | string | `pip install -r requirements.txt` | Installs the app's dependencies before tests run |
| `coverage-threshold` | number | `70` | Minimum total line coverage, percent |
| `publish-image` | boolean | `false` | Build the Docker image, and push it to GHCR on a push to the default branch |
| `fail-on-gate` | boolean | `true` | Fail the run when the lint or coverage gate fails; `false` only reports it in the outputs |

## Outputs

| Name | Description |
|---|---|
| `lint-passed` | `'true'` when `ruff check` and `ruff format --check` both passed |
| `coverage` | Total line coverage, percent (e.g. `'84.2'`) |
| `coverage-passed` | `'true'` when coverage met `coverage-threshold` |
| `image-pushed` | `'true'` when the image was pushed to GHCR; `'false'` otherwise, including when `publish-image` is off |

With `fail-on-gate: false`, a failing gate doesn't fail the run, so a later job can read
the outputs and decide:

```yaml
  report:
    needs: ci
    runs-on: ubuntu-latest
    steps:
      - run: echo "coverage ${{ needs.ci.outputs.coverage }}%, lint ${{ needs.ci.outputs.lint-passed }}"
```

## What a consumer must provide

All paths are relative to `working-directory`.

- `requirements.txt`, or a custom `install-command`
- Tests that pytest discovers. `pytest` is installed only if `install-command` didn't
  already install it, so your own pin wins.
- A `Dockerfile`, if `publish-image` is on
- Ruff and coverage configuration in your own `pyproject.toml` (excludes, `omit`, rule
  selection). The workflow passes no config of its own.

## Behaviour notes

- **Coverage** runs `pytest --cov=.`, so everything under `working-directory` counts.
  `omit` tests, vendored code and scripts in your coverage config.
- **Lint** runs `ruff check .` and `ruff format --check .`. Both always run, so one log
  shows every finding.
- **Image push rule:** the image is built on every run (with `publish-image`) but pushed
  only on a `push` to the caller's default branch. PRs, other branches and
  `workflow_dispatch` build without pushing.
- **Image tags:** `ghcr.io/<owner>/<repo>:<default-branch>` (e.g. `:main`, or `:master`
  for a repo whose default branch is `master`) and `:sha-<7-char commit>`. Characters
  Docker doesn't allow in a tag, such as `/`, become `-`.
- **The built image isn't shared** with later jobs. A consumer's smoke test must build
  from source (e.g. `docker compose up --build`).
- **Tool pins:** `ruff` and `pytest-cov` are pinned in `python.yml` (the `env:` block), so
  a new ruff release can't break consumers on `@v1`. `pytest` is deliberately unpinned.
- **Permissions:** the workflow sets none of its own, so jobs get what the caller grants.

## Running locally

```bash
bash examples/python-app/check.sh   # same checks and pins as python.yml, on the sample app
bash scripts/lint-workflows.sh      # actionlint + shellcheck on the workflows (needs docker)
bash scripts/check-pins.sh          # tool pins in python.yml and check.sh match
bash scripts/check-readme.sh        # every input and output has a row in this README
```

The self-test (`.github/workflows/self-test.yml`) runs all of these, plus fixtures that
prove each gate fails: `examples/low-coverage` fails only coverage, and
`examples/lint-failure` fails only lint.

## Versioning

Releases are semver tags `v1.x.y`, plus a moving major tag `v1` that consumers pin.

Breaking changes need a new major (`v2`). Breaking means:

- removing or renaming an input or output
- changing an input's default
- changing the image tags
- changing the push rule

Changing a tool pin is a **minor** release, since lint rules can tighten. Adding an input
or output is a minor release.

To release, tag the commit on `main` and move `v1` to it:

```bash
git tag v1.x.y <sha>
git tag -f v1 <sha>
git push origin v1.x.y
git push -f origin v1
```

## Consumers

| Repo | Uses | CI |
|---|---|---|
| [bone-edge-analysis](https://github.com/Korzt/bone-edge-analysis) | `python.yml@v1`: 70% coverage gate, image to GHCR, plus its own compose smoke job | [![CI](https://github.com/Korzt/bone-edge-analysis/actions/workflows/ci.yml/badge.svg)](https://github.com/Korzt/bone-edge-analysis/actions/workflows/ci.yml) |
