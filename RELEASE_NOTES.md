# SentrySearch — 版本与发布说明

## 构建 2026-07-03(x86_64 · 当前最新)

- Release: https://github.com/Xie1433223/SentrySearch-2.0/releases/tag/2026-07-03
- 资产 `SentrySearch.app.zip`(375 MB / 393,324,063 字节),x86_64,app 版本 0.1.0
- SHA256: `a4826be4ed7780f9b36e5dce9bc79e218aa176d4af890f0e8bce04219d1f332a`
- 用 `ditto -c -k --keepParent` 打包,保留全部 547 个符号链接(Qt Frameworks / dylib 版本链),解压即结构完整
- Gatekeeper 拦截属正常(ad-hoc 签名),需 `xattr -dr com.apple.quarantine`
- 构建对齐(模型 / profile / 输出表 schema)见 [`BUILD_ALIGNMENT.md`](BUILD_ALIGNMENT.md)

---

## TestKit 2026-06-01(历史)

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
