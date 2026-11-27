# `google-suite-kit`：Google 全家桶配置与一键部署 Skill

一套**跨环境、跨 Agent 可直接复用**的 Google 生态全栈配置与决策技能包，覆盖：

- **Google One 会员档位与权益额度**：Free / Google AI Pro / Google AI Ultra（5x & 20x）完整额度对比与赠金抵扣规则
- **Google Cloud Platform（GCP）**：`gcloud` CLI、Always Free 常年免费 8 件套、多项目隔离、`Spend Cap` 硬锁、95% 自动停机熔断器与 Cloud Run 弹性任务
- **Google Workspace（GWS）**：原生托管插件、`gws`（`@googleworkspace/cli` 全量接口）、`gwscli`（Google 官方 MCP 护栏版）与 Apps Script 4 选 1 矩阵及个人号避坑指南
- **Google Colab 与 Labs**：`google-colab-cli` 无头算力与 32 MiB 零本地流量直传云盘；Flow / Veo / Lyria / NotebookLM 官方合规通道与外部 Chrome（`chrome_devtools` MCP）双模式连接

---

## 一键安装到任意 Agent / 新环境

### 1. Antigravity（Windows PowerShell）

```powershell
# 全局安装（所有项目可用）
Copy-Item -Path ".\google-suite-kit" -Destination "$HOME\.gemini\config\skills\google-suite-kit" -Recurse -Force

# 或仅安装到当前项目
Copy-Item -Path ".\google-suite-kit" -Destination ".\.agents\skills\google-suite-kit" -Recurse -Force
```

### 2. Antigravity / Claude Code / Codex / Cursor（macOS & Linux）

```bash
# Antigravity 全局技能目录
cp -R ./google-suite-kit ~/.gemini/config/skills/google-suite-kit

# Claude Code 全局技能目录
cp -R ./google-suite-kit ~/.claude/skills/google-suite-kit

# 通用项目级共享目录（Cursor / Codex / Antigravity 均支持）
mkdir -p ./.agents/skills && cp -R ./google-suite-kit ./.agents/skills/google-suite-kit
```

---

## 从 GitHub Release 一键下载安装（v1.0.0）

可直接从 [Releases 页面](https://github.com/gamble-max/google-suite-kit/releases/latest) 下载 `google-suite-kit-v1.0.0.zip` 或 `google-suite-kit-v1.0.0.tar.gz`，或用一行命令安装到 Antigravity 全局技能目录：

### Windows PowerShell

```powershell
irm "https://github.com/gamble-max/google-suite-kit/releases/latest/download/google-suite-kit-v1.0.0.zip" -OutFile "$env:TEMP\google-suite-kit.zip"
Expand-Archive "$env:TEMP\google-suite-kit.zip" "$env:TEMP\gsk-tmp" -Force
Copy-Item "$env:TEMP\gsk-tmp\google-suite-kit" "$HOME\.gemini\config\skills\google-suite-kit" -Recurse -Force
```

### macOS / Linux

```bash
curl -fsSL "https://github.com/gamble-max/google-suite-kit/releases/latest/download/google-suite-kit-v1.0.0.tar.gz" -o /tmp/google-suite-kit.tar.gz
mkdir -p ~/.gemini/config/skills && tar -xzf /tmp/google-suite-kit.tar.gz -C /tmp && cp -R /tmp/google-suite-kit ~/.gemini/config/skills/
```

---

## 目录结构

```text
google-suite-kit/
├── SKILL.md                                      # 主技能入口（含会员额度总表、接口决策表与一键接管流程）
├── references/
│   ├── 01-google-one-tiers-and-credits.md        # Google One 各档位额度明细与 GCP 常年免费 8 件套清单
│   ├── 02-gcp-governance-and-cloud-run.md        # 多项目分层治理、Spend Cap 硬锁、熔断器与 Cloud Run 模板
│   ├── 03-workspace-interfaces-matrix.md         # Workspace 四通道对比与个人 @gmail.com 授权避坑
│   ├── 04-colab-labs-and-browser-ops.md          # Colab 流式直传、Labs 合规路线与 Chrome 调试双模式
│   └── 05-security-tradeoffs-and-design-notes.md # Google 出厂安全锁底层逻辑、子代理升级机制与合规边界
├── scripts/
│   ├── bootstrap-google-suite.ps1                # Windows 一键环境盘点与组件安装脚本
│   └── bootstrap-google-suite.sh                 # macOS / Linux 一键环境盘点与组件安装脚本
└── templates/
    ├── mcp-config.example.json                   # chrome_devtools MCP 双模式配置模板（含 9223 零弹窗独立目录）
    ├── spend-caps-and-budgets.ps1                # GCP 项目 API 启用与预算核查脚本模板
    └── stream-hf-to-gdrive.py                    # Colab 3 并发纯内存流式直传 Google Drive 模板
```

## 快速开始（新环境交接给新 Agent）

将本目录复制进新环境的 `skills/` 后，直接对新 Agent 说：

> “读取 `google-suite-kit` 技能，先运行 `--check-only` / `-CheckOnly` 盘点本机环境，然后按我的会员档位帮我一键部署 Google 全家桶。”
