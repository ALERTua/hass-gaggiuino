# https://github.com/casey/just
set dotenv-load

[windows]
set shell := ["powershell.exe", "-NoLogo", "-Command"]
[unix]
set shell := ["sh", "-c"]

# The tests and Home Assistant need fcntl, so on Windows the Linux recipes run in WSL.
# WSL_DISTRO picks the distro (default: the default distro of WSL).
# WSL_UV is the path of uv inside WSL.
# WSL_VENV is the environment inside WSL, apart from the Windows .venv of the project.
root := replace(justfile_directory(), "\\", "/")
wsl_distro := env("WSL_DISTRO", "")
wsl_args := if wsl_distro == "" { "" } else { "-d " + wsl_distro }
wsl_uv := env("WSL_UV", "~/.local/bin/uv")
wsl_venv := env("WSL_VENV", "~/.venvs/hass-gaggiuino")

# Install all dependency groups
install:
    uv sync --all-groups

# Upgrade all dependencies
upgrade:
    uv sync --all-groups --upgrade

# Format and lint the code, and check the types
lint:
    uv run ruff format
    uv run ruff check --fix
    uv run ty check

# Run the unit tests in parallel
test *args: (_run "pytest" "-n" "auto" args)

# Run the unit tests in one process
test-serial *args: (_run "pytest" args)

# Run the unit tests with coverage
cov *args: (_run "pytest" "-n" "auto" "--cov=custom_components.gaggiuino" "--cov-report=term-missing" "--cov-fail-under=95" args)

# Run the end-to-end tests against a real machine at GAGGIUINO_BASE_URL
test-e2e *args: (_run "pytest" "-m" "e2e" "tests/e2e" args)

# Start Home Assistant with the integration and the configuration in the folder config
develop: (_run "hass" "--config" "config" "--debug")

# Run all pre-commit hooks on all files
pre:
    uv run pre-commit run --all-files

# Update the revs of the pre-commit hooks
pre-update:
    uv run pre-commit autoupdate

# Show the outdated direct dependencies
uv-outdated *args:
    uv tree -d 1 --universal --outdated {{args}}

# Run a command in the uv environment on Linux: in WSL on Windows
[windows]
_run +args:
    wsl.exe {{wsl_args}} --cd {{root}} --exec bash -c 'UV_PROJECT_ENVIRONMENT={{wsl_venv}} UV_CONCURRENT_INSTALLS=1 PYTHONPATH=. {{wsl_uv}} run --exact {{args}}'

# Run a command in the uv environment on Linux: in WSL on Windows
[unix]
_run +args:
    PYTHONPATH=. uv run --exact {{args}}

# Show the recipes
help:
    @just --list
