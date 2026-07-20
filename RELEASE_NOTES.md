# SentrySearch — 版本与发布说明

## 构建 2026-07-03(x86_64 · 当前最新)

- Release: https://github.com/Xie1433223/SentrySearch-2.0/releases/tag/2026-07-03
- 资产 `SentrySearch.app.zip`(375 MB / 393,324,063 字节),x86_64,app 版本 0.1.0
- SHA256: `a4826be4ed7780f9b36e5dce9bc79e218aa176d4af890f0e8bce04219d1f332a`
- 用 `ditto -c -k --keepParent` 打包,保留全部 547 个符号链接(Qt Frameworks / dylib 版本链),解压即结构完整
- Gatekeeper 拦截属正常(ad-hoc 签名),需 `xattr -dr com.apple.quarantine`
- 构建对齐(模型 / profile / 输出表 schema)见 [`BUILD_ALIGNMENT.md`](BUILD_ALIGNMENT.md)

---

## 源码包 2026-07-20(删 local 后端版 · 当前最新源码)

- 重新打包 `source/sentrysearch-project.tar.gz`,对齐本地 6/24 源码快照(此前 tar.gz 滞留在 6/1)
- 移除 local Qwen3-VL 后端(`sentrysearch/local_embedder.py` 与 `tests/test_local_embedder.py`),分析/表格统一走 llamacpp 或 minimax 后端
- 新增 `sentrysearch/model_utils.py`、`tests/test_excel_writer.py`;`excel_writer.py` / `output_spec.py` / `gui/settings_tab.py` / `cli.py` 等同步调整
- 清理打包杂质:去掉 24 MB 的 `match_1_00m00s-00m05s.mp4` 样本视频及 `.coverage` / `.DS_Store` / `*.pyc` / 空 `mmproj/.cache/` 目录树,体积 24 MB → 523 KB
- SHA256: `3ed161ecfc03af0e119be638ac6d180ee530218ebb869f7045cd18b0deb206c3`
- 与上方 Release `SentrySearch.app.zip`(2026-07-03)的关系:本源码包已删 local 后端,但 app 仍由旧源码构建;待 Intel Mac Pro 上重 build 后再发新 Release 对齐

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
