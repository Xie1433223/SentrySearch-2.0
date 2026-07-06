# SentrySearch

> 视频空镜素材自动打标与统计表生成工具 · Intel Mac Pro (x86_64) 构建
>
> Gemma 4 31B(Q4_K_M)视觉模型 + BGE-M3 检索 · PySide6 GUI · llama.cpp 本地推理

---

## 这是什么

SentrySearch 把一批视频空镜素材自动分析、打标,并产出对齐爱奇艺空镜素材 V1.0 标准的 **11 列 xlsx 统计表**(画面类别 / 镜别 / 运镜 / 拍摄时段 / 天气 / 是否有人物 / 画面细节描述 …)。整条链路本地推理,素材不出机器。

> 构建对齐(模型权重、`batch_fast` profile、输出表 schema、低配 Mac 清单)见 [`BUILD_ALIGNMENT.md`](BUILD_ALIGNMENT.md)。

## 下载

| 构建 | 文件 | 大小 | 架构 | SHA256 |
| --- | --- | --- | --- | --- |
| 2026-07-03(当前最新) | [`SentrySearch.app.zip`](https://github.com/Xie1433223/SentrySearch-2.0/releases/download/2026-07-03/SentrySearch.app.zip) | 375 MB | x86_64 | `a4826be4…1f332a` |

完整哈希与校验方法见 [`SHA256SUMS`](SHA256SUMS)。

```bash
# 下载后校验(与上表 / SHA256SUMS 一致即可)
shasum -a 256 SentrySearch.app.zip
# a4826be4ed7780f9b36e5dce9bc79e218aa176d4af890f0e8bce04219d1f332a  SentrySearch.app.zip
```

安装:

1. 解压 `SentrySearch.app.zip`,把 `SentrySearch.app` 拖进 `/Applications`。
2. 若 Gatekeeper 拦截(签名是 ad-hoc,属正常):`xattr -dr com.apple.quarantine /Applications/SentrySearch.app`。

## 模型权重(~22 GB,不在仓库内)

22 GB 的 GGUF 权重被 `.gitignore` 排除,**`git clone` 不会带模型**。两种方式拿到带模型的可用 app:

- **直接下 Release 的 `SentrySearch.app.zip`** —— 模型已内置,解压即用(推荐)。
- 从源码自行构建:模型清单与缓存链接方式见 [`MODELS.md`](MODELS.md) 与 [`models/MODELS_INCLUDED.txt`](models/MODELS_INCLUDED.txt)。

## 从源码安装 / 构建

详见 [`README_INSTALL_INTEL.md`](README_INSTALL_INTEL.md)。关键脚本:

```bash
./scripts/install_on_intel.sh    # 安装依赖、链接模型缓存
./scripts/verify_on_intel.sh     # 安装后冒烟验证
./scripts/build_app_on_intel.sh  # 在 Intel 机上本地打 .app
```

## 版本与发布说明

见 [`RELEASE_NOTES.md`](RELEASE_NOTES.md)。

## 仓库结构

```
SentrySearch-2.0/
├── README.md                  # 本文件
├── LICENSE                    # 专有 / 保留所有权利
├── BUILD_ALIGNMENT.md         # 构建对齐说明(模型 / profile / schema)
├── MODELS.md                  # 模型权重说明(~22 GB,gitignored)
├── README_INSTALL_INTEL.md    # 安装 / 构建指南
├── RELEASE_NOTES.md           # 版本与发布说明
├── SHA256SUMS                 # 源码包 + Release 资产校验
├── .gitignore
├── models/
│   └── MODELS_INCLUDED.txt    # 内置模型清单
├── scripts/
│   ├── install_on_intel.sh
│   ├── verify_on_intel.sh
│   ├── build_app_on_intel.sh
│   └── _link_gguf_cache.sh
└── source/
    └── sentrysearch-project.tar.gz   # 源码包
```

## 许可

本仓库为**专有项目,保留所有权利(All Rights Reserved)**。公开仅用于阅读、审查,以及通过本仓库的 GitHub Releases 下载分发。未经版权人事先书面许可,不得复制、再分发、商用或用于训练 ML 模型。完整文本见 [`LICENSE`](LICENSE)。

第三方组件(PySide6/Qt、llama.cpp、Gemma 权重、BGE-M3)保留各自原始许可,本项目不对其主张权利。
