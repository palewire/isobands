.DEFAULT_GOAL := help

UV ?= uv
UV_PYTHON ?=
PACKAGE ?=
PYTHON ?= python3
COVERAGE_FAIL_UNDER ?= 80
TEST_WORKERS ?= 0
GDAL_CONFIG ?= gdal-config
PACKAGE_CHECK_DIR ?= .package-check
PACKAGE_CHECK_PYTHON ?=
BENCHMARK_REPEATS ?=
BENCHMARK_WARMUPS ?= 1
BENCHMARK_GRID ?= 500x1000
BENCHMARK_RESULTS_DIR ?= benchmarks/results
GDAL_CONFIG_PATH = $(shell command -v "$(GDAL_CONFIG)" 2>/dev/null)
UV_ENV = UV_NO_ENV_FILE=1 GDAL_CONFIG="$(GDAL_CONFIG_PATH)" PATH="$(dir $(GDAL_CONFIG_PATH)):$$PATH"
# GDAL is never installed from uv.lock. Bring your own: activate a conda-forge
# environment that has GDAL (CI does this with palewire/setup-gdal v2 and
# `bindings: true`, then syncs with uv), or run `make install-gdal-binding` to
# build the Python binding against a system GDAL.
# When VIRTUAL_ENV is set, uv installs into that environment instead of .venv.
UV_ACTIVE = $(if $(VIRTUAL_ENV),--active)
RUN = $(UV_ENV) $(if $(UV_PYTHON),UV_PYTHON=$(UV_PYTHON)) $(UV) run --no-sync $(UV_ACTIVE)
SYNC = $(UV_ENV) $(UV) sync --inexact --locked $(UV_ACTIVE) $(if $(UV_PYTHON),--python $(UV_PYTHON))
BENCHMARK_RUN = PYTHONPATH="$(CURDIR)/src" $(UV_ENV) $(if $(UV_PYTHON),UV_PYTHON=$(UV_PYTHON)) $(UV) run --group benchmark --no-sync $(UV_ACTIVE)

.PHONY: all help bootstrap install-gdal-binding link-skills prune-worktrees run dependency-check workflow-check suppression-check manifest-check gdal-check install install-all install-dev install-test install-docs install-benchmarks benchmark-smoke benchmark check verify diff-check lint format-check format fix type-check test test-serial test-parallel coverage build package-check package-verify docs docs-check linkcheck build-docs serve-docs hooks clean

help: ## Show available commands
	@awk 'BEGIN {FS = ":.*## "}; /^[a-zA-Z0-9_-]+:.*## / {printf "%-18s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

bootstrap: gdal-check ## Prepare this checkout and install locked dependencies
	$(UV_ENV) $(PYTHON) scripts/worktree_bootstrap.py --uv "$(UV)"
	$(MAKE) link-skills

link-skills: ## Link .claude/skills to .github/skills so Claude Code finds the project skills
	@if [ -e .claude/skills ] && [ ! -L .claude/skills ]; then \
		echo ".claude/skills is a real folder, not a link. Move it aside first (keep any skills you wrote there), then run make link-skills again." >&2; \
		exit 1; \
	fi
	mkdir -p .claude
	ln -sfn ../.github/skills .claude/skills

prune-worktrees: ## List finished worktrees that are safe to remove (ARGS=--apply removes them)
	$(PYTHON) scripts/worktree_prune.py $(ARGS)

run: ## Run any command in the project environment, for example: make run ARGS="pytest -x"
	$(RUN) $(ARGS)

install: install-all ## Install all development dependencies

gdal-check: ## Verify that gdal-config is available and report its GDAL version
	@command -v "$(GDAL_CONFIG)" >/dev/null || { echo "Install GDAL and set GDAL_CONFIG to its gdal-config executable."; exit 2; }
	@echo "Using GDAL $$($(GDAL_CONFIG) --version)"

install-gdal-binding: gdal-check ## Build the Python GDAL binding that matches the system GDAL
	$(UV_ENV) $(UV) pip install $(if $(VIRTUAL_ENV),,--python .venv) numpy setuptools wheel
	$(UV_ENV) $(UV) pip install $(if $(VIRTUAL_ENV),,--python .venv) --no-build-isolation "GDAL==$$($(GDAL_CONFIG) --version)"

install-all: gdal-check ## Install every optional dependency group
	$(SYNC) --all-groups

install-dev: gdal-check ## Install dependencies for static checks
	$(SYNC) --group dev

install-test: gdal-check ## Install dependencies for tests
	$(SYNC) --group test

install-docs: gdal-check ## Install dependencies for documentation
	$(SYNC) --group docs

install-benchmarks: gdal-check ## Install benchmark dependencies
	$(SYNC) --group benchmark

all: verify ## Run the complete verification suite

check: diff-check lint format-check type-check dependency-check workflow-check suppression-check ## Run fast, non-mutating code checks

verify: check test manifest-check build docs-check ## Run all local CI checks

diff-check: ## Check the diff for whitespace errors
	git diff --check

lint: ## Check code with Ruff
	$(RUN) ruff check

format-check: ## Check formatting with Ruff
	$(RUN) ruff format --check

format: ## Format code with Ruff
	$(RUN) ruff format

fix: ## Apply Ruff lint fixes and formatting
	$(RUN) ruff check --fix
	$(RUN) ruff format

# ty rejects a VIRTUAL_ENV that is a conda environment, so hand it over as CONDA_PREFIX.
type-check: ## Check static types with ty
	$(RUN) env -u VIRTUAL_ENV $(if $(VIRTUAL_ENV),CONDA_PREFIX="$(VIRTUAL_ENV)") ty check

dependency-check: ## Check dependency declarations with Deptry
	$(RUN) deptry .

workflow-check: ## Audit GitHub Actions workflows with Zizmor
	$(RUN) zizmor .github/workflows

suppression-check: ## Fail if lint or type-check suppressions grew past the baseline
	$(RUN) python scripts/check_suppression_inventory.py

manifest-check: ## Check source distribution contents
	$(RUN) check-manifest

test: ## Run tests
	$(RUN) pytest -n $(TEST_WORKERS) -sv

test-serial: TEST_WORKERS = 0
test-serial: test ## Run tests without parallel workers

test-parallel: TEST_WORKERS = auto
test-parallel: test ## Run independent tests with parallel workers

coverage: ## Enforce coverage for PACKAGE
	@test -n "$(PACKAGE)" || { echo "Set PACKAGE to the library import name."; exit 2; }
	$(RUN) pytest -n $(TEST_WORKERS) --cov="$(PACKAGE)" --cov-branch --cov-report=term-missing:skip-covered --cov-fail-under="$(COVERAGE_FAIL_UNDER)" -sv

build: ## Build source and wheel distributions
	rm -rf dist
	$(UV_ENV) $(UV) build --sdist --wheel
	$(UV_ENV) $(UV) run --only-group dev twine check dist/*

benchmark-smoke: install-benchmarks ## Run fixture benchmark correctness smoke test
	$(BENCHMARK_RUN) python -m benchmarks --mode smoke --repeats $(if $(BENCHMARK_REPEATS),$(BENCHMARK_REPEATS),2) --warmups $(BENCHMARK_WARMUPS) --grid $(BENCHMARK_GRID) --json "$(BENCHMARK_RESULTS_DIR)/smoke.json" --markdown "$(BENCHMARK_RESULTS_DIR)/smoke.md"

benchmark: install-benchmarks ## Run full downloaded-data benchmark
	$(BENCHMARK_RUN) python -m benchmarks --mode full --repeats $(if $(BENCHMARK_REPEATS),$(BENCHMARK_REPEATS),5) --warmups $(BENCHMARK_WARMUPS) --grid $(BENCHMARK_GRID) --json "$(BENCHMARK_RESULTS_DIR)/full.json" --markdown "$(BENCHMARK_RESULTS_DIR)/full.md"

package-check: ## Build, install, and import PACKAGE in the active environment (which must already have GDAL)
	@test -n "$(PACKAGE)" || { echo "Set PACKAGE to the library import name."; exit 2; }
	@set -e; rm -rf "$(PACKAGE_CHECK_DIR)"; trap 'rm -rf "$(PACKAGE_CHECK_DIR)"' EXIT; mkdir -p "$(PACKAGE_CHECK_DIR)/dist"; \
	python_executable="$(PACKAGE_CHECK_PYTHON)"; \
	if test -z "$$python_executable"; then python_executable="$$($(RUN) python -c 'import sys; print(sys.executable)')"; fi; \
	"$$python_executable" -c 'import geopandas, numpy, pyproj, shapely, xarray; from osgeo import gdal; print("GDAL", gdal.VersionInfo("RELEASE_NAME"))'; \
	$(UV_ENV) $(UV) build --wheel --out-dir "$(PACKAGE_CHECK_DIR)/dist"; \
	$(UV_ENV) $(UV) pip install --python "$$python_executable" --reinstall --no-deps "$(PACKAGE_CHECK_DIR)"/dist/*.whl; \
	"$$python_executable" -c 'import importlib; importlib.import_module("$(PACKAGE)")'; \
	rm -rf "$(PACKAGE_CHECK_DIR)"

package-verify: package-check coverage ## Run package import and coverage checks

docs: ## Build HTML documentation
	$(RUN) sphinx-build -M html docs docs/_build

docs-check: ## Build documentation and fail on warnings
	$(RUN) sphinx-build -M html docs docs/_build -W --keep-going -E

linkcheck: ## Check documentation links and fail on warnings
	$(RUN) sphinx-build -M linkcheck docs docs/_build -W --keep-going

build-docs: docs ## Build HTML documentation

serve-docs: ## Serve documentation with live reload
	$(RUN) sphinx-autobuild -b html docs docs/_build/html

hooks: ## Run all pre-commit hooks (may modify files)
	$(RUN) pre-commit run --all-files

clean: ## Remove generated files and caches
	rm -rf build dist docs/_build .coverage htmlcov .pytest_cache .ruff_cache .ty
	find . -maxdepth 1 -type d -name "*.egg-info" -prune -exec rm -rf {} +
	find . -path ./.venv -prune -o -type d -name __pycache__ -prune -exec rm -rf {} +
