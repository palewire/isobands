# Contributing

Thanks for improving `isobands`. Please open an issue for substantial changes
and keep pull requests focused. Document user-facing behavior changes in
`docs/`, `README.md`, and the `Unreleased` section of `CHANGELOG.md`.

## Required GDAL installation

Development supports the exact GDAL **3.10.2**, **3.11.5**, **3.12.2**, and
**3.13.2** baselines. Install matching system development headers and bindings.
The PyPI GDAL package is source-only and compiles against the system library;
do not select bindings for a different GDAL release.

Install GDAL 3.13.2 with your Linux/macOS package manager or from source, then
verify:

```sh
gdal-config --version  # must print 3.13.2
```

Windows contributors should use a conda-forge environment for the native
dependency, matching the Windows CI smoke job:

```sh
conda create -n isobands python=3.13
conda activate isobands
conda install -c conda-forge gdal=3.13.2 geopandas numpy pyproj shapely xarray
```

## Development workflow

GDAL is not installed from `uv.lock`, because GDAL's PyPI package is source-only
and must be built against a native library of the same version. Bring GDAL in
one of two ways.

With conda-forge (any supported version, Windows included), create an
environment, activate it, and sync into it:

```sh
conda create -n isobands -c conda-forge python=3.13 gdal=3.13
conda activate isobands
make bootstrap
```

With a system GDAL (`gdal-config` on your path), install the matching binding
into the project environment:

```sh
make bootstrap
make install-gdal-binding
```

`make bootstrap` installs the locked dependencies and, in a worktree, links the
shared `.env` file if one exists. When a conda environment is active, the make
commands install into it and keep its GDAL. Run `make check` for quick checks and
`make verify` before opening a pull request. `make prune-worktrees` lists
finished worktrees you can remove.

To test another GDAL release, create a conda environment with that version
(for example `gdal=3.10`) and run `make install-test` then `make test`.

Continuous integration uses
[palewire/setup-gdal](https://github.com/palewire/setup-gdal) v2 to install GDAL
(from conda-forge, with `bindings: true` for the Python bindings, or from the
system). The action does not install uv or sync the project: the workflows add
`astral-sh/setup-uv` and run `uv sync --inexact --active` themselves, and for
system GDAL they build the bindings with `uv pip install --no-build-isolation`.
A representative set of GDAL, Python and operating system combinations runs on
every pull request. The full grid runs only when started by hand from the
Actions tab (Continuous deployment, Run workflow, grid `full`) and on release
tags. Nothing runs on a schedule.

### GDAL support policy

We support the four newest GDAL feature releases plus any version pinned by a
downstream project. When a new feature release ships, add it to the test matrix
in `.github/workflows/continuous-deployment.yaml`, add it to the tested list in
`src/isobands/_diagnostics.py`, move the upper bound of the `gdal` extra in
`pyproject.toml`, and drop the oldest.

For a complete local run, install all locked dependency groups and run the
suite:

```sh
make install
make verify
```

Useful focused checks include:

```sh
make install-docs
make docs-check
make package-check PACKAGE=isobands
```

Use `UV_NO_ENV_FILE=1` when invoking `uv` directly, as the Makefile does.
Keep tests serial while the suite is small; use `make test-serial` for
debugging shared state.

## Documentation and examples

Sphinx source is in `docs/` and uses MyST Markdown. Add public behavior to the
guide and keep the API reference page (`docs/api.md`) current. Build strictly with
`make docs-check`, then run `make linkcheck`. The hosted URL is kept as plain
text in source until deployment makes it available.

Run the real-world example without writing tracked files:

```sh
python examples/air_temperature.py
```

The compact fixture is generated from the pinned NOAA/NCEP source only when
explicitly requested:

```sh
UV_NO_ENV_FILE=1 uv run --no-sync python \
  tests/generate_air_temperature_fixture.py --download
```

Review the checksum and metadata in
`examples/data/air_temperature_time0.source.json` after regeneration.

## Benchmarks

Run the checked-in fixture smoke benchmark before changing benchmark code:

```sh
make benchmark-smoke
```

Run the full comparison when timing behavior changes:

```sh
make benchmark
```

The full run interpolates the pinned native 25x53 source slice to its
configured benchmark grid outside timing, validates both workflows, and writes
reports under `benchmarks/results/`. Benchmark results are informational; do
not add performance thresholds or claim the contour algorithm itself is faster.

## Releases

See [RELEASING.md](RELEASING.md) for the release checklist. Trusted Publishing
and remote environment configuration are maintainer-owned setup tasks. Do not
create tags, releases, deployments, or package publications without explicit
maintainer approval.
