#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
PROJECT_DIR="${PACKAGE_DIR}/work/project"

if [[ "$(uname -m)" != "x86_64" && "${ALLOW_NON_INTEL:-0}" != "1" ]]; then
  echo "ERROR: build must run on Intel macOS x86_64. Current arch: $(uname -m)" >&2
  exit 1
fi

if [[ ! -d "${PROJECT_DIR}" ]]; then
  echo "ERROR: project not installed at ${PROJECT_DIR}. Run scripts/install_on_intel.sh first." >&2
  exit 1
fi

cd "${PROJECT_DIR}"
uv sync --extra llamacpp --extra gui --group test --group build

# Make sure the built .app can also see the bundled models at runtime, even
# if the user only ran the build step without going through install.
source "${SCRIPT_DIR}/_link_gguf_cache.sh"

uv run python build_app.py --target-arch x86_64
"${SCRIPT_DIR}/verify_on_intel.sh" --skip-tests
