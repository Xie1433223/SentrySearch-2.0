# Models — Not in This Repo

The 22 GB of model weights this project needs to run are **not** tracked in
this GitHub repository. GitHub's hard limit is 100 MB per file, and the
weights are spread across many large GGUF / embedder files, so they live
on the original backup drive instead.

## What's in this repo

```
models/
└── MODELS_INCLUDED.txt   ← human-readable manifest (kept)
embedder/                 ← gitignored (BGE-M3 cache, on backup drive only)
llamacpp/                 ← gitignored (Gemma 4 weights, on backup drive only)
```

The full file list that *would* be in `models/` is documented in
[`models/MODELS_INCLUDED.txt`](models/MODELS_INCLUDED.txt).

## Source of truth: the backup drive

The canonical copy of `models/` lives at:

```
/Volumes/macpro-backup/SentrySearch-Backup/models/
```

If you cloned this repo on a fresh machine and need to run SentrySearch,
copy or symlink the `models/` directory from that backup location.

## The install script already handles this

[`scripts/install_on_intel.sh`](scripts/install_on_intel.sh) will, when
run on the Intel Mac Pro test machine, automatically:

1. Verify the machine is x86_64.
2. Extract `source/sentrysearch-project.tar.gz` into `work/project/`.
3. Create three symlinks so both the source tree and the built `.app`
   can find the model files:

   ```
   work/models                         → <test-kit>/models/
   work/project/models                 → <test-kit>/models/
   ~/.cache/llama.cpp/gemma4-31b       → <test-kit>/models/llamacpp/gemma4-31b/
   ```

So as long as `models/` is sitting next to the install script, no manual
setup is required. If the backup drive is not mounted when the script
runs, the symlink steps fail fast with a clear error.

## If you need to replace the models

Either keep the directory layout identical
(`llamacpp/gemma4-31b/gemma-4-31B-it-Q4_K_M.gguf` + `mmproj-F16.gguf`,
`embedder/bge-m3/...`), or point SentrySearch at a custom location via
the `SENTRYSEARCH_GGUF_DIR` environment variable (highest priority in
`vision_utils._build_gguf_candidates`), or set the paths directly in
the GUI Settings panel.

## Why not Git LFS?

Git LFS would technically work, but the free tier's 1 GB / month egress
budget gets burned through in a single clone of this tree. For a
single-machine internal tool that already has a working backup drive,
the extra LFS infrastructure isn't worth the operational cost.
