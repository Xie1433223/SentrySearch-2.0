#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
WORK_DIR="${PACKAGE_DIR}/work"
PROJECT_DIR="${WORK_DIR}/project"
SOURCE_ARCHIVE="${PACKAGE_DIR}/source/sentrysearch-project.tar.gz"

if [[ "$(uname -m)" != "x86_64" && "${ALLOW_NON_INTEL:-0}" != "1" ]]; then
  echo "ERROR: this installer must run on Intel macOS x86_64. Current arch: $(uname -m)" >&2
  echo "Set ALLOW_NON_INTEL=1 only for script dry-runs; do not use that as Intel validation." >&2
  exit 1
fi

if [[ ! -f "${SOURCE_ARCHIVE}" ]]; then
  echo "ERROR: source archive not found: ${SOURCE_ARCHIVE}" >&2
  exit 1
fi

mkdir -p "${WORK_DIR}"
rm -rf "${PROJECT_DIR}"
tar -xzf "${SOURCE_ARCHIVE}" -C "${WORK_DIR}"

if [[ ! -d "${PROJECT_DIR}" ]]; then
  echo "ERROR: archive did not create ${PROJECT_DIR}" >&2
  exit 1
fi

MODEL_SOURCE=""
if [[ -d "${PACKAGE_DIR}/models/llamacpp" ]]; then
  MODEL_SOURCE="${PACKAGE_DIR}/models"
elif [[ -d "${PACKAGE_DIR}/../../models/llamacpp" ]]; then
  MODEL_SOURCE="$(cd "${PACKAGE_DIR}/../.." && pwd)/models"
fi

# Link the bundled models into every place the source tree and the built
# .app will look for them:
#   work/models              — referenced by the test kit's MODELS_INCLUDED.txt
#   work/project/models      — vision_utils.PROJECT_ROOT (parents[2]) for `uv run sentrysearch ...`
#   ~/.cache/llama.cpp/...   — vision_utils fallback for the PyInstaller .app
# Existing real dirs/files at those targets are preserved (no clobber).
ensure_model_link() {
  local link_path="$1" source_path="$2"
  if [[ -z "${MODEL_SOURCE}" || ! -d "${source_path}" ]]; then
    return 0
  fi
  if [[ -L "${link_path}" ]]; then
    ln -sfn "${source_path}" "${link_path}"
  elif [[ ! -e "${link_path}" ]]; then
    ln -sfn "${source_path}" "${link_path}"
  else
    echo "WARNING: ${link_path} already exists and is not a symlink; leaving untouched. Set SENTRYSEARCH_GGUF_DIR to override." >&2
  fi
}

if [[ -n "${MODEL_SOURCE}" ]]; then
  ensure_model_link "${WORK_DIR}/models"     "${MODEL_SOURCE}"
  ensure_model_link "${PROJECT_DIR}/models"  "${MODEL_SOURCE}"
  mkdir -p "${HOME}/.cache/llama.cpp"
  ensure_model_link "${HOME}/.cache/llama.cpp/gemma4-31b" \
                     "${MODEL_SOURCE}/llamacpp/gemma4-31b"
  echo "Linked models: ${WORK_DIR}/models -> ${MODEL_SOURCE}"
  echo "Linked dev path: ${PROJECT_DIR}/models -> ${MODEL_SOURCE}"
  echo "Linked app cache: ${HOME}/.cache/llama.cpp/gemma4-31b -> ${MODEL_SOURCE}/llamacpp/gemma4-31b"
else
  echo "WARNING: no bundled/repo-local models found. Configure GGUF/mmproj paths in the GUI Settings tab." >&2
fi

if ! command -v brew >/dev/null 2>&1; then
  echo "ERROR: Homebrew is required on the Intel test machine." >&2
  exit 1
fi

if ! command -v ffmpeg >/dev/null 2>&1; then
  brew install ffmpeg
fi

if ! command -v llama-server >/dev/null 2>&1; then
  brew install llama.cpp
fi

if ! command -v uv >/dev/null 2>&1; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="${HOME}/.local/bin:${PATH}"
fi

cd "${PROJECT_DIR}"
uv sync --extra llamacpp --extra gui --group test

if [[ "${RUN_TESTS:-1}" == "1" ]]; then
  uv run pytest -q
fi

if [[ "${BUILD_APP:-1}" == "1" ]]; then
  uv run python build_app.py --target-arch x86_64
  "${SCRIPT_DIR}/verify_on_intel.sh" --skip-tests
fi

cat <<EOF

SentrySearch Intel setup complete.

Project: ${PROJECT_DIR}
App:     ${PROJECT_DIR}/dist/SentrySearch.app

Open the app from Finder or run:
open "${PROJECT_DIR}/dist/SentrySearch.app"
EOF
