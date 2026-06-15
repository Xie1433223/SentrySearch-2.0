#!/usr/bin/env bash
# Idempotently link the test kit's bundled Gemma 4 31B GGUF model into
# ~/.cache/llama.cpp/ so the built SentrySearch.app can find it at runtime.
#
# vision_utils._build_gguf_candidates() (sentrysearch/vision_utils.py) lists
# ~/.cache/llama.cpp/gemma4-31b as a fallback search path, but only if the
# directory and files actually exist. After this helper runs, both the source
# tree (`uv run sentrysearch ...`) and the built .app can find the models
# without any environment variable.
#
# Sourced by:
#   - scripts/install_on_intel.sh (after model source is detected)
#   - scripts/build_app_on_intel.sh (so a "build-only" run still sets up the link)
#
# This script never clobbers an existing real file/directory at the target
# path. If something is already there and it's not a symlink, it warns and
# leaves it alone — set SENTRYSEARCH_GGUF_DIR to override.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

MODEL_SOURCE=""
if [[ -d "${PACKAGE_DIR}/models/llamacpp/gemma4-31b" ]]; then
  MODEL_SOURCE="${PACKAGE_DIR}/models"
elif [[ -d "${PACKAGE_DIR}/../../models/llamacpp/gemma4-31b" ]]; then
  MODEL_SOURCE="$(cd "${PACKAGE_DIR}/../.." && pwd)/models"
fi

if [[ -z "${MODEL_SOURCE}" || ! -d "${MODEL_SOURCE}/llamacpp/gemma4-31b" ]]; then
  # No bundled 31B model in this test kit; nothing to do.
  exit 0
fi

CACHE_DIR="${HOME}/.cache/llama.cpp"
TARGET="${CACHE_DIR}/gemma4-31b"
SOURCE="${MODEL_SOURCE}/llamacpp/gemma4-31b"

mkdir -p "${CACHE_DIR}"

if [[ -L "${TARGET}" ]]; then
  # Existing symlink: refresh the target in case the model dir moved.
  ln -sfn "${SOURCE}" "${TARGET}"
elif [[ ! -e "${TARGET}" ]]; then
  ln -sfn "${SOURCE}" "${TARGET}"
else
  echo "WARNING: ${TARGET} already exists and is not a symlink; leaving untouched." >&2
  echo "         Set SENTRYSEARCH_GGUF_DIR=/path/to/gemma4-31b to override." >&2
  exit 0
fi

echo "Linked app cache: ${TARGET} -> ${SOURCE}"
