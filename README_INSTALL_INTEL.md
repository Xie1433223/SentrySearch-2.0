# SentrySearch Intel Mac Pro 测试安装包

这个包用于在 Intel Mac Pro 测试机上安装并构建 SentrySearch x86_64 GUI `.app`。

当前包不包含旧的 `SentrySearch.app`，因为旧 `.app` 是 arm64，不能作为 Intel 测试依据。测试机必须在 x86_64 macOS 环境本地安装依赖并构建。

## 包内容

- `source/sentrysearch-project.tar.gz`：已修改后的项目源码，不包含 `.venv`、构建产物和缓存。
- `scripts/install_on_intel.sh`：一键安装依赖、运行测试、构建 x86_64 `.app`。
- `scripts/build_app_on_intel.sh`：只构建 `.app`。
- `scripts/verify_on_intel.sh`：验证测试、CLI 参数和 `.app` 架构。
- `models/`：已内置本地运行模型，包括 Gemma 4 GGUF/mmproj 和 BGE-M3 缓存。
- `models/MODELS_INCLUDED.txt`：模型文件清单和使用说明。
- `SHA256SUMS`：源码包校验和。

## Intel 测试机前置条件

测试机需要：

- Intel Mac Pro，`uname -m` 应输出 `x86_64`
- Homebrew
- 网络可访问 Python/uv/PyPI
- 足够磁盘空间，建议 80GB+

## ⚠️ 如果你从 GitHub clone 这个仓库——先把 22 GB 模型放回去

**本仓库的 `models/` 只保留 `MODELS_INCLUDED.txt` 一份清单文档，22 GB 权重（`embedder/`、`llamacpp/gemma4-31b/`）被 `.gitignore` 排除，GitHub 100 MB 单文件硬限制推不上去。** 详见 [`MODELS.md`](MODELS.md)。

不先把模型放回去就直接跑 `install_on_intel.sh`，脚本里的软链步骤会指向空目录，Gemma 4 启动必失败。

### 方案 A：你有原始安装包或备份盘

最直接——把 `models/` 整个目录复制或软链到当前仓库根目录：

```bash
# 复制（占 22 GB 空间）
cp -R /Volumes/macpro-backup/SentrySearch-Backup/models ./

# 或软链（不占空间，备份盘需保持挂载）
ln -s /Volumes/macpro-backup/SentrySearch-Backup/models models
```

确认能看见 `models/llamacpp/gemma4-31b/gemma-4-31B-it-Q4_K_M.gguf` + `mmproj-F16.gguf` 和 `models/embedder/bge-m3/`。

### 方案 B：你自己从 HuggingFace 下过

保持原仓库目录布局（`models/llamacpp/gemma4-31b/` 和 `models/embedder/bge-m3/`），把文件填进去即可；或者直接用环境变量把 SentrySearch 指向你自己的 GGUF 目录，跳过软链：

```bash
export SENTRYSEARCH_GGUF_DIR=/path/to/your/gemma4-31b
./scripts/install_on_intel.sh
```

`SENTRYSEARCH_GGUF_DIR` 在 `vision_utils._build_gguf_candidates` 里优先级最高，会覆盖软链 fallback。

### 方案 C：从 GitHub Releases 下载预打包的 `models.tar`

如果 release 页面挂了 `models.tar.xx`，下载后：

```bash
tar xf models.tar -C .
ls models/llamacpp/gemma4-31b/  # 确认有 .gguf 文件
```

### 验证模型就位

```bash
ls models/llamacpp/gemma4-31b/gemma-4-31B-it-Q4_K_M.gguf
ls models/llamacpp/gemma4-31b/mmproj-F16.gguf
ls models/embedder/bge-m3/ | head
```

三个命令都列出文件就 OK。**任何一条 missing 就先别跑 install 脚本。**

## 快速安装

在 Intel Mac Pro 上进入本目录：

```bash
cd SentrySearch-Intel-MacPro-TestKit
./scripts/install_on_intel.sh
```

安装脚本会：

1. 检查当前机器是否为 x86_64。
2. 解压源码到 `work/project`。
3. 把包内 `models/` 链接到 `work/models`。
4. 安装 `ffmpeg`、`llama.cpp`、`uv` 依赖。
5. 运行 `uv run pytest -q`。
6. 执行 `uv run python build_app.py --target-arch x86_64`。
7. 校验 `.app` 主程序和 native 库架构。

构建完成后 `.app` 位于：

```text
work/project/dist/SentrySearch.app
```

## 内置模型

本包已经包含运行所需的本地模型：

```text
models/
  llamacpp/gemma4-31b/
    gemma-4-31B-it-Q4_K_M.gguf
    mmproj-F16.gguf
  embedder/bge-m3/
```

安装脚本会自动建好三条软链，让源码和 `.app` 都能找到模型：

- `work/models` → test kit 根 `models/`（test kit 内部约定）
- `work/project/models` → test kit 根 `models/`（`uv run sentrysearch` 用 `vision_utils.PROJECT_ROOT` 解析）
- `~/.cache/llama.cpp/gemma4-31b` → test kit 根 `models/llamacpp/gemma4-31b`（PyInstaller `.app` 用，命中 `vision_utils._build_gguf_candidates` 的 fallback 路径）

test kit 不自带 26B 模型，因此 `~/.cache/llama.cpp/gemma4-26b-a4b` 不会建链，查找时自然跳过，不会误命中。

如果你替换模型，**保持软链指向的目录内容结构不变**（即 `gemma-4-31B-it-Q4_K_M.gguf` + `mmproj-F16.gguf`），或者直接在 GUI Settings 里手动选 GGUF / mmproj。已存在的真实文件/目录不会被覆盖，install 脚本会跳过并提示用 `SENTRYSEARCH_GGUF_DIR` 覆盖。

如果不想用软链，也可以 `export SENTRYSEARCH_GGUF_DIR=/path/to/gemma4-31b` 启动 `.app` 或 CLI，它在 `vision_utils._build_gguf_candidates` 中具有最高优先级。

## 手动验收命令

```bash
cd work/project
uv run pytest -q
uv run sentrysearch --help
uv run sentrysearch index --help
uv run sentrysearch search --help
uv run sentrysearch analyze --help
uv run python build_app.py --target-arch x86_64
file dist/SentrySearch.app/Contents/MacOS/SentrySearch
```

`file` 输出必须包含 `x86_64` 或 `universal`。

## 运行模式

Intel 本地 CPU 版支持：

- `batch-fast`：推荐默认批量快扫档，强制 CPU/no-offload、每个 chunk 只抽 1 帧、低上下文，适合先粗筛大目录。
- `amd-metal`：实验档，`-ngl 999`，通过 llama.cpp Metal 后端尝试使用 AMD Radeon Pro W6800X Duo；当前 Gemma 4 视觉图在 W6800X Duo 上可能触发 GPU timeout。
- `cpu-fast`：CPU 回退验收档，`-ngl 0`、2 帧采样、较低上下文，适合排查 Metal/驱动问题。
- `cpu-quality`：质量档，4 帧采样、更高上下文，适合离线慢速分析。

CLI 示例：

```bash
uv run sentrysearch index /path/to/videos --backend llamacpp --llama-profile batch-fast
uv run sentrysearch search "test query" --backend llamacpp --llama-profile batch-fast --no-trim
```

### 批量快扫建议

批量工作时优先减少模型调用次数，而不是只压低视频码率。推荐先用较长 chunk、无 overlap、低分辨率、1 帧采样跑粗索引：

```bash
uv run sentrysearch index /path/to/videos \
  --backend llamacpp \
  --llama-profile batch-fast \
  --chunk-duration 120 \
  --overlap 0 \
  --target-resolution 360 \
  --target-fps 1 \
  --frame-fps 0.1 \
  --max-frames 1 \
  --vision-max-tokens 80
```

质量优先时再对命中的文件或时间段用 `amd-metal` / `cpu-fast` 和更短 chunk 复扫。

当前实测基线（Intel Xeon W-3275M，Gemma 4 31B Q4_K_M，`batch-fast`，1 帧，80 tokens）：

- 新版 `~/llama.cpp-gemma4-metal/build/bin/llama-server` 可加载 Gemma 4 + mmproj。
- 强制 CPU/no-offload 路径稳定完成，单个 5 秒样本端到端索引约 78 秒，其中视觉描述约 37 秒。
- `amd-metal` 可加载模型，但 Gemma 4 vision 在 W6800X Duo 上会触发 Metal command-buffer timeout；暂不建议批量使用。

如果模型不在默认位置（手动从其他位置索引），可以显式指定：

```bash
--gguf-model /path/to/model.gguf --mmproj /path/to/mmproj-F16.gguf
```
