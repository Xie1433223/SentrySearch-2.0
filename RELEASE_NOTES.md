# SentrySearch Intel Mac Pro TestKit

Package date: 2026-06-01

This package contains the SentrySearch source after the Intel CPU runtime changes:

- Shared llama.cpp runtime profiles: `cpu-fast` and `cpu-quality`
- CLI overrides for GGUF, mmproj, threads, context size, and GPU layers
- GUI Settings controls for Intel CPU profile configuration
- PyInstaller build support for `--target-arch x86_64`
- Intel installation and verification scripts

Validation on the packaging machine:

```text
uv run pytest -q
293 passed
```

Important: the packaging machine is arm64. Final x86_64 app validation must be performed on the Intel Mac Pro test machine by running:

```bash
./scripts/install_on_intel.sh
```
