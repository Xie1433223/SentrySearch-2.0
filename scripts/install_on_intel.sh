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
# A bundle is "real" only if the actual Gemma 4 GGUF + mmproj files are
# present. A bare `models/llamacpp/` directory (e.g. a GitHub clone where
# the 22 GB weights are .gitignore'd) does NOT count.
if [[ -f "${PACKAGE_DIR}/models/llamacpp/gemma4-31b/gemma-4-31B-it-Q4_K_M.gguf" ]] \
   && [[ -f "${PACKAGE_DIR}/models/llamacpp/gemma4-31b/mmproj-F16.gguf" ]]; then
  MODEL_SOURCE="${PACKAGE_DIR}/models"
elif [[ -f "${PACKAGE_DIR}/../../models/llamacpp/gemma4-31b/gemma-4-31B-it-Q4_K_M.gguf" ]] \
     && [[ -f "${PACKAGE_DIR}/../../models/llamacpp/gemma4-31b/mmproj-F16.gguf" ]]; then
  MODEL_SOURCE="$(cd "${PACKAGE_DIR}/../.." && pwd)/models"
fi

# If we found no bundled weights AND the user hasn't pointed
# SentrySearch at a custom GGUF location, abort with a clear pointer
# to the README. The most common cause is a fresh GitHub clone — the
# 22 GB weights are .gitignore'd, so the repo only ships the manifest.
# Fail fast here so we don't waste minutes installing Homebrew deps,
# llama.cpp, and uv before the real failure (Gemma 4 load error) hits.
if [[ -z "${MODEL_SOURCE}" && -z "${SENTRYSEARCH_GGUF_DIR:-}" ]]; then
  cat >&2 <<EOF
ERROR: No model weights found in this clone.

This repository's models/ directory contains only MODELS_INCLUDED.txt.
The 22 GB of Gemma 4 31B GGUF + BGE-M3 embedder weights are
.gitignore'd because GitHub caps single files at 100 MB, so a fresh
clone from GitHub has no usable models until you restore them.

Pick one self-config path (full steps in README_INSTALL_INTEL.md):

  A. Copy or symlink models/ from your backup drive (or original kit):
       ln -s /Volumes/macpro-backup/SentrySearch-Backup/models models

  B. Point SentrySearch at your own GGUF download via env var
     (highest priority in vision_utils._build_gguf_candidates):
       export SENTRYSEARCH_GGUF_DIR=/path/to/your/gemma4-31b

  C. Download a prebuilt models.tar from the GitHub Releases page
     and untar it into the repo root.

For details, see:
  - README_INSTALL_INTEL.md, section "⚠️ 如果你从 GitHub clone..."
  - MODELS.md

Aborting before any brew / llama.cpp / uv install to avoid wasting time.
EOF
  exit 1
fi

# Link the bundled models into every place the source tree and the built
# .app will look for them:
#   work/models              — referenced by the test kit's MODELS_INCLUDED.txt
#   work/project/models      — vision_utils.PROJECT_ROOT (parents[2]) for `uv run sentrysearch ...`
#   ~/.cache/llama.cpp/...   — vision_utils fallback for the PyInstaller .app
# Existing real dirs/files at those targets are preserved (no clobber).
# Skipped entirely if MODEL_SOURCE is empty and SENTRYSEARCH_GGUF_DIR is
# set — the user is providing their own path.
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
elif [[ -n "${SENTRYSEARCH_GGUF_DIR:-}" ]]; then
  echo "No bundled models; using SENTRYSEARCH_GGUF_DIR=${SENTRYSEARCH_GGUF_DIR} (env override)."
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
