#!/usr/bin/env bash
set -euo pipefail

SKIP_TESTS=0
if [[ "${1:-}" == "--skip-tests" ]]; then
  SKIP_TESTS=1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
PROJECT_DIR="${PACKAGE_DIR}/work/project"
APP_PATH="${PROJECT_DIR}/dist/SentrySearch.app"
APP_EXE="${APP_PATH}/Contents/MacOS/SentrySearch"

if [[ ! -d "${PROJECT_DIR}" ]]; then
  echo "ERROR: project not installed at ${PROJECT_DIR}" >&2
  exit 1
fi

cd "${PROJECT_DIR}"

if [[ "${SKIP_TESTS}" != "1" ]]; then
  uv run pytest -q
fi

uv run sentrysearch --help >/dev/null
uv run sentrysearch index --help | grep -q -- "--llama-profile"
uv run sentrysearch search --help | grep -q -- "--llama-profile"
uv run sentrysearch analyze --help | grep -q -- "--llama-profile"

if [[ ! -x "${APP_EXE}" ]]; then
  echo "ERROR: app executable not found: ${APP_EXE}" >&2
  exit 1
fi

APP_FILE_OUTPUT="$(file "${APP_EXE}")"
APP_FILE_OUTPUT_LOWER="$(printf '%s' "${APP_FILE_OUTPUT}" | tr '[:upper:]' '[:lower:]')"
echo "${APP_FILE_OUTPUT}"
if [[ "${APP_FILE_OUTPUT}" != *"x86_64"* && "${APP_FILE_OUTPUT_LOWER}" != *"universal"* ]]; then
  echo "ERROR: app executable is not x86_64/universal." >&2
  exit 1
fi

BAD_NATIVE="$(
  find "${APP_PATH}/Contents" \( -name '*.dylib' -o -name '*.so' \) -type f -print0 \
    | xargs -0 file \
    | awk '/Mach-O/ && $0 !~ /x86_64/ && tolower($0) !~ /universal/ { print; bad=1 } END { exit bad ? 0 : 0 }'
)"

if [[ -n "${BAD_NATIVE}" ]]; then
  echo "ERROR: found native libraries that are not x86_64/universal:" >&2
  echo "${BAD_NATIVE}" >&2
  exit 1
fi

CACHE_LINK="${HOME}/.cache/llama.cpp/gemma4-31b"
CACHE_GGUF="${CACHE_LINK}/gemma-4-31B-it-Q4_K_M.gguf"
if [[ ! -e "${CACHE_LINK}" ]]; then
  echo "WARNING: ${CACHE_LINK} does not exist. The built .app will fail to find the GGUF model at runtime." >&2
  echo "         Re-run scripts/install_on_intel.sh, or set SENTRYSEARCH_GGUF_DIR=/path/to/gemma4-31b before launching the .app." >&2
elif [[ -L "${CACHE_LINK}" && ! -f "${CACHE_GGUF}" ]]; then
  echo "ERROR: ${CACHE_LINK} is a symlink but its target is missing ${CACHE_GGUF##*/}." >&2
  echo "       Re-link the cache or restore the model files." >&2
  exit 1
fi

echo "Intel verification passed."
