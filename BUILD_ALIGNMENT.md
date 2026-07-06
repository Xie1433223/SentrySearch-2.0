# SentrySearch 当前构建对齐说明

> 用途：把这台机器上 `dist/SentrySearch.app` 的**模型 / 输出表格 / 采样频率**等关键配置固定下来，供另一台低版本 Mac 上的 SS 做对齐。
>
> 所有取值均来自源码与实际打包产物，最后核对日期 **2026-06-16**。

---

## 1. 基本信息

| 项目 | 取值 |
|---|---|
| App 名称 | SentrySearch |
| 版本 | `0.1.0`（`pyproject.toml` 与 `Info.plist` 的 `CFBundleShortVersionString` / `CFBundleVersion` 均为 `0.1.0`） |
| 架构 | **x86_64**（Intel Mac Pro 测试构建，`build_app.py --target-arch x86_64`） |
| 形态 | PySide6 GUI 桌面应用（`.app`），PyInstaller 打包 |
| TestKit 打包日期 | 2026-06-01（见 `RELEASE_NOTES.md`） |
| 构建产物路径 | `work/project/dist/SentrySearch.app` |
| 后端（默认） | `embedder_backend = "llamacpp"`（GUI Settings 默认） |
| 本地服务端口 | `127.0.0.1:8888`（llama-server） |
| 默认运行档位 | **`batch_fast`**（x86_64 自动选中，见下文 §3） |

---

## 2. 模型配置

### 2.1 视觉模型（用于画面描述）

| 项目 | 取值 |
|---|---|
| 模型 | **Gemma 4 31B Instruct** |
| 量化 | Q4_K_M |
| 文件 | `gemma-4-31B-it-Q4_K_M.gguf`（约 **17 GB**） |
| mmproj | `mmproj-F16.gguf`（约 **1.1 GB**） |
| 位置（TestKit 内置） | `models/llamacpp/gemma4-31b/` |

**模型解析顺序**（`vision_utils._build_gguf_candidates`，成对匹配 `gguf + mmproj-F16.gguf`，命中即用）：

1. 环境变量 `SENTRYSEARCH_GGUF_DIR`（最高优先级）
2. 仓库内 `models/llamacpp/gemma4-31b/`
3. `~/.cache/llama.cpp/gemma4-31b/`
4. 仓库内 `models/llamacpp/gemma4-26b-a4b/`（26B，本机未自带）
5. `~/.cache/llama.cpp/gemma4-26b-a4b/`（26B，本机未自带）

> 对齐要点：低版本 Mac 上必须让 31B 的 `gguf` + `mmproj-F16.gguf` 这一对文件出现在上述任一路径下（推荐建同样的软链 `~/.cache/llama.cpp/gemma4-31b → 模型目录`，或设 `SENTRYSEARCH_GGUF_DIR`）。否则会回退到不存在的 26B 路径并报“模型未找到”。

### 2.2 文本 Embedder（用于检索/索引）

| 项目 | 取值 |
|---|---|
| 模型 | **BGE-M3**（sentence-transformers） |
| 位置 | `models/embedder/bge-m3/`（HF 缓存结构 `blobs/refs/snapshots`） |

> 对齐要点：低版本 Mac 需同样内置或可解析到 BGE-M3 缓存，否则首次运行会从 HuggingFace 重新下载。

### 2.3 后端开关（GUI Settings）

| 键 | 默认值 | 说明 |
|---|---|---|
| `embedder_backend` | `"llamacpp"` | 1.0 行为；`minimax` 为 2.0 云端选项（M3，仅 Settings 暴露，未全链路实现） |
| `gguf_model_path` / `mmproj_path` | 空 | 留空即走 §2.1 的自动解析；手动指定优先级最高 |
| `llamacpp_port` | `8888` | |
| `llamacpp_threads` | `default_threads()`（= `os.cpu_count()`） | |
| `llamacpp_ctx_size` | `2048`（Settings 初始显示值；实际生效随档位，见 §3） | |
| `minimax_base_url` | `https://api.minimaxi.com/v1` | 仅 minimax 后端用 |
| `minimax_chat_model` / `minimax_embed_model` | `MiniMax-M3` | |

---

## 3. 运行档位 / Profile（llama.cpp）

`llamacpp_config.py` 定义 4 个档位，**Intel x86_64 默认选中 `batch_fast`**。

| 档位 (CLI) | 内部 key | ngl (GPU 层) | threads | ctx_size | frame_fps | max_frames | vision_max_tokens | 说明 |
|---|---|---|---|---|---|---|---|---|
| **batch-fast** ⭐默认 | `batch_fast` | 0（纯 CPU） | `default_inference_threads` | **1536** | **0.2** | **1** | **80** | 批量快扫，每 chunk 抽 1 帧、低 token，先粗筛大目录 |
| amd-metal | `amd_metal` | 999 | `default_gpu_threads`(cpu//2) | 2048 | 0.5 | 2 | 512 | 实验档，AMD Metal；Gemma4 视觉在 W6800X Duo 易 timeout |
| cpu-fast | `cpu_fast` | 0 | `default_inference_threads` | 2048 | 0.5 | 2 | 512 | CPU 回退验收 |
| cpu-quality | `cpu_quality` | 0 | `default_threads` | 4096 | 1.0 | 4 | 512 | 质量档，4 帧高上下文，离线慢扫 |

> `frame_fps` 含义：送入视觉模型的前抽取帧率（如 `0.2` ≈ 每 5 秒 1 帧）；`max_frames` 是单个 chunk/视频的帧数上限；`vision_max_tokens` 限视觉描述输出长度。

---

## 4. 采样频率

SentrySearch 有**三层采样**，对齐时三者都要对齐。

### 4.1 索引预处理（chunk 切片 + 降码率）— `chunker.py` / GUI Index 默认

| 参数 | 默认值 | 说明 |
|---|---|---|
| `default_chunk_duration` | **30** sec | 单个 chunk 时长 |
| `default_overlap` | **5** sec | chunk 间重叠 |
| `default_target_resolution` | **480** px | 预处理目标高度（宽按比例缩放） |
| `default_target_fps` | **5** fps | 预处理目标帧率 |

> 这是 ffmpeg 降码率参数，不等于送视觉模型的帧率；只是减小 payload。

### 4.2 视觉模型采样 — 随档位（见 §3）

`batch_fast` 档位下视觉采样为 **frame_fps=0.2 / max_frames=1 / vision_max_tokens=80**，即每个 chunk 只抽 1 帧做描述。

### 4.3 分析模式（Analysis，逐秒逐帧）— GUI Settings 默认

| 参数 | 默认值 | 说明 |
|---|---|---|
| `analysis_fps` | **0.5** | 1 帧 / 2 秒（均匀采样） |
| `analysis_max_frames` | **120** | 单视频抽帧上限，长片兜底 |

逐秒模式产物：每帧一段中文描述（示例见 `analysis.md`：`## 00:00 …`），并把整段聚合成**一行**素材条目写入 xlsx。

### 4.4 CLI `analyze` 自适应抽帧（`compute_sample_times`）

按视频时长自适应 1–6 帧（与 GUI 的 fps 均匀采样是不同路径，CLI 才走）：

| 时长 | 抽帧数 | 位置 |
|---|---|---|
| < 10 s | 1 | 中点 |
| < 60 s | 3 | 起点 / 中点 / 末点 |
| < 300 s | 5 | 起点 / 1/4 / 中 / 3/4 / 末点 |
| ≥ 300 s | 6 | 0~末点均匀 6 个 |

---

## 5. 输出表格设置（iQiyi 空镜素材信息统计表）

依据 `output_spec.py`（爱奇艺空镜素材标签整理标准 V1.0）+ `excel_writer.py`。

### 5.1 表结构

| 项 | 值 |
|---|---|
| 表名（概念） | 爱奇艺空镜素材信息统计表（`DEFAULT_TITLE`，**不写入表体**） |
| Sheet 名 | `素材信息` |
| 列数 | **11**（dataclass 共 15 字段，其中 `device/date/description/camera_motion` 保留但不写出） |
| 样式 | 无合并单元格 / 无填充 / 无边框 / 无冻结窗格（刻意精简） |

### 5.2 列定义（顺序固定，逐字对齐）

| # | 表头（必须逐字一致） | 列宽 | 来源字段 |
|---|---|---|---|
| A | 序号 | 23.0 | id（正整数） |
| B | 素材文件名（文件名全称） | 23.0 | filename |
| C | 内容类别 | 23.0 | category |
| D | 素材大小 G | **12.0** | size_gb |
| E | 标签（3-6个、最少3个语句标签） | 23.0 | tags（`、`连接，3–6 个） |
| F | 景别 | 23.0 | shot_type |
| G | 画面细节描述 | 23.0 | detail（≤100 字） |
| H | 气氛时间 | 23.0 | time_of_day |
| I | 天气 | 23.0 | weather（可空） |
| J | 画面内是否有人 | 23.0 | has_people |
| K | 拍摄地理位置（国家_省_市_区/县（区域）_地点） | 23.0 | location |

### 5.3 行高与字体

| 项 | 值 |
|---|---|
| 表头行高 | 16.0 |
| 数据行高 | 31.0 |
| 默认行高 | 19.0 |
| 表头字体 | Calibri 10 |
| 数据字体 | DengXian 11 |

### 5.4 受控词表（`output_spec.py`，枚举强校验）

| 字段 | 枚举数 | 取值 |
|---|---|---|
| 内容类别 category | 11 | 城市 / 自然 / 乡村 / 天气现象 / 道路交通 / 人群活动 / 动物昆虫 / 室内 / 古代 / 静物 / 其它 |
| 景别 shot_type | 7 | 鸟瞰镜头 / 远景 / 全景 / 中景 / 中近景 / 近景 / 特写 |
| 镜头运动 camera_motion | 15 | 固定镜头 / 前推 / 后拉 / 左摇 / 右摇 / 左移动 / 右移动 / 跟随 / 升起 / 降低 / 甩 / 航拍 / 变焦 / 俯拍 / 仰拍 |
| 气氛时间 time_of_day | 13 | 日出前 / 日出 / 上午 / 中午 / 下午 / 日落 / 黄昏 / 黄昏转夜晚 / 夜晚 / 深夜 / 夜晚转日出 / 长时间延时 / 其它 |
| 天气 weather | 8 | 正常天气 / 下雨 / 下雪 / 阴天 / 刮风 / 雾天 / 多云 / 其它（允许空） |
| 是否有人 has_people | 2 | 有人 / 无人 |

模块导入时用 `assert` 固定枚举数量（11/7/15/13/8），改词表会直接启动失败。

### 5.5 字段校验规则（`validate_entry`）

- 序号：正整数；文件名、拍摄设备必填
- 拍摄日期：`YYYY-MM-DD`
- 素材大小：>0
- 标签：3–6 个；一句话描述：30–80 字
- 画面细节：≤100 字
- 地理位置：`国家_省_市_区/县_地点`，1–5 段

### 5.6 输出文件

- 路径：**与源视频同目录**，文件名 `{视频原名}.xlsx`（如 `A_0070….mov` → `A_0070….mov.xlsx`）
- 视觉输出若返回非严格 JSON，走 `parse_structured_output` 的正则兜底（先剥 `<think>`，再 JSON，最后逐词表正则匹配）

---

## 6. 低版本 Mac 对齐 Checklist

把对方 SS 对齐到本机构建，逐项核对：

- [ ] **版本** = `0.1.0`，**架构** = x86_64（`file …/Contents/MacOS/SentrySearch` 含 `x86_64`）
- [ ] **后端** = `llamacpp`（GUI Settings → Backend）
- [ ] **视觉模型**：`gemma-4-31B-it-Q4_K_M.gguf` + `mmproj-F16.gguf` 可被解析（软链 `~/.cache/llama.cpp/gemma4-31b` 或设 `SENTRYSEARCH_GGUF_DIR`）
- [ ] **Embedder**：BGE-M3 缓存可用（`models/embedder/bge-m3`）
- [ ] **档位** = `batch-fast`（或确认与目标一致）
- [ ] **采样**：chunk 30 / overlap 5 / target_resolution 480 / target_fps 5
- [ ] **分析采样**：analysis_fps 0.5 / analysis_max_frames 120
- [ ] **输出表**：11 列、表头逐字一致、词表枚举数量 11/7/15/13/8、sheet 名 `素材信息`、字体 DengXian 11 / Calibri 10
- [ ] 系统依赖：`brew install ffmpeg`（本地视觉后端解码需要）

---

## 7. 关键源码索引

| 关注点 | 文件 |
|---|---|
| 运行档位 / 采样参数 | `sentrysearch/llamacpp_config.py` |
| 视觉模型解析 / llama-server 启动 | `sentrysearch/vision_utils.py` |
| chunk 切片与预处理默认 | `sentrysearch/chunker.py` |
| 输出表 schema / 词表 / 校验 | `sentrysearch/output_spec.py` |
| xlsx 写出（列宽/字体/表头） | `sentrysearch/excel_writer.py` |
| 逐帧聚合成一行 / 自适应抽帧 | `sentrysearch/material_aggregator.py` |
| GUI Settings 全部默认值 | `sentrysearch/gui/settings_tab.py`（`DEFAULTS` 字典） |
| Analysis worker / xlsx 落盘 | `sentrysearch/gui/workers.py` |
