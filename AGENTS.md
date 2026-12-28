# Agent Guide

`isobands` is an open-source Python library that makes filled contour maps
from gridded data using GDAL.

## Repository Structure

- `src/isobands/`: The library package.
- `tests/`: Tests for the library and for the helper scripts.
- `docs/`: Sphinx documentation source.
- `benchmarks/` and `examples/`: Benchmark harness and example scripts.
- `scripts/`: Development helpers (worktree setup, suppression check).
- `.github/workflows/`: Continuous integration, documentation, and release workflows.
- `.github/skills/`: Agent skills. `.github/copilot-instructions.md` points here.
- `Makefile`: Common development and verification commands.

## Project Setup

`isobands` needs GDAL and matching Python bindings from one of the supported
feature releases (3.10, 3.11, 3.12, or 3.13). GDAL is not in `uv.lock`'s
installed set: CI installs it with `palewire/setup-gdal` v2 (GDAL only, from
conda-forge or the system; with `bindings: true` it also provides conda Python
and the bindings) and then installs uv and syncs the project in its own steps.
Local work uses an active conda environment with GDAL or
`make install-gdal-binding` against a system GDAL. See `CONTRIBUTING.md`. The
one `gdal` extra in `pyproject.toml` is only for users who run
`pip install isobands[gdal]`. The support policy: the four newest GDAL feature
releases plus any version pinned by a downstream project.

Keep only publishable, user-facing optional features in
`[project.optional-dependencies]`. Development, test, documentation, benchmark,
and notebook tools belong in `[dependency-groups]`.

Keep tests serial until the independent test suite is large enough for parallel
workers to reduce wall-clock time. Use `make test-parallel` to try parallel
workers and `make test-serial` when debugging shared-state tests.

## Documentation

Document the package's public behavior in the Sphinx source under `docs/`.
Update it with every user-facing API or behavior change, and build it with
`make docs-check`. The documentation workflow builds the site on pushes and
pull requests and deploys only its reviewed build artifact.

## Development Workflow

Set up a checkout or linked worktree with:

```sh
make bootstrap
```

Use these commands while making changes:

```sh
make check   # Fast, non-mutating lint, format, type, dependency, workflow, and suppression checks
make verify  # Full local CI suite: checks, tests, manifest, build, and docs
make test-serial  # Debug tests without parallel workers
make test-parallel  # Run independent tests with parallel workers
make prune-worktrees  # List finished worktrees that are safe to remove
```

Use `make fix` or `make format` only when changes to source files are
intended. `make hooks` may also modify files.

Verify the wheel can be installed and imported, and that coverage holds:

```sh
make package-check PACKAGE=isobands
make coverage PACKAGE=isobands
```

Lint and type-check suppressions are counted in
`scripts/suppression_baseline.json`. `make suppression-check` fails if they grow.

## Changelog

For user-facing behavior, compatibility, or security changes, add a concise
entry under the appropriate `Unreleased` category in `CHANGELOG.md`. Do not
add entries for internal-only changes. Maintainers move entries into versioned
release sections.

## Releases

Follow `RELEASING.md`. Agents may prepare release notes and validate a release,
but must not create tags, publish packages, create GitHub Releases, or deploy
documentation without explicit human approval. After the release change is
merged, the maintainer's approved follow-up is to create the exact version tag,
wait for the approved package publication to complete, and then create the
public GitHub Release from that tag with concise notes based on its
`CHANGELOG.md` section. Verify that the release is not a draft or prerelease
and points to the expected tag and merge commit.

## Change Guidelines

- Keep production code, tests, package configuration, and documentation aligned.
- Add tests for new library behavior under `tests/`.
- Use the configured Ruff and ty checks; do not introduce duplicate tooling
  without a project need.
- Never commit `.env` files or credentials. Ask a person before publishing,
  tagging, releasing, or deploying anything.
- Do not commit generated build output, virtual environments, or `.env` files.
