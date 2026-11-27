---
name: google-suite-kit
description: >-
  Comprehensive Google ecosystem reference, Google One membership quota matrix (Free / AI Pro / AI Ultra 5x & 20x), multi-interface selection guide, and one-click new-environment bootstrap for GCP (gcloud, Always Free, Spend Caps, Cloud Run), Google Workspace (native plugins, gws, gwscli, Apps Script), Colab CLI, and Google Labs (Flow, Veo, Lyria, NotebookLM, external Chrome CDP). Use when setting up a new machine/agent, choosing Google APIs/CLIs, planning Google One / GCP credits, or deploying cost-safe Google Cloud & Workspace workflows.
---

# `google-suite-kit`：Google 全家桶配置与一键部署指南

本技能用于在新机器、新对话或新 Agent 中**零试错配置和复用 Google 全栈基础设施**，涵盖 Google One 会员额度规划、GCP 预算防刷护栏、Google Workspace 多接口选型、Colab 算力直传、以及 Google Labs / 外部 Chrome 自动化。

---

## 1. 新环境 / 新 Agent 一键接管流程（4 步）

1. **环境盘点（只读，不改系统）**：
   - Windows 运行 [bootstrap-google-suite.ps1](./scripts/bootstrap-google-suite.ps1) `-CheckOnly`
   - macOS / Linux 运行 [bootstrap-google-suite.sh](./scripts/bootstrap-google-suite.sh) `--check-only`
2. **确认用户画像**：询问用户两件事：① 当前 **Google One 会员档位**（Free / AI Pro / AI Ultra 5x / AI Ultra 20x）；② 需要启用的模块（GCP / `gws` / `gwscli` / Colab / 外部 Chrome `chrome_devtools`）。
3. **按需一键安装**：通过脚本参数安装对应 CLI（`gws`、`gwscli`、`google-colab-cli`、`chrome-devtools-mcp`）并生成 [mcp-config.example.json](./templates/mcp-config.example.json) 对应的 MCP 配置。
4. **授权与预算防刷验证**：引导用户完成最小权限 OAuth 登录（`gws auth login --scopes "..."` 避开个人号 `invalid_scope` 坑），并按 [02-gcp-governance-and-cloud-run.md](./references/02-gcp-governance-and-cloud-run.md) 为付费项目配置 `Spend Cap` 与 95% 停机熔断器。

---

## 2. Google One 会员档位与生态额度速查总表

| 权益 / 额度项 | **Free（免费版）** | **Google AI Pro**（\$19.99/月） | **Google AI Ultra 5x**（\$99.99/月） | **Google AI Ultra 20x**（\$199.99/月） |
| :--- | :--- | :--- | :--- | :--- |
| **Google One 云端存储** | 15 GB | 5 TB | 20 TB | **30 TB**（支持家庭共享） |
| **Gemini App / Antigravity 配额** | 基础免费额度 | 4x 免费版 | 5x Pro 档位 | **20x Pro 档位**（优先前沿模型） |
| **Google Cloud 开发者月度赠金** | \$0 | **\$10 / 月** | **\$40 / 月** | **\$100 / 月**（1 年有效期，**通吃 Gemini / Vertex / Maps / Firebase / GCP**） |
| **Google Colab 计算单元** | 免费受限 T4 | **200 单元 / 月** | **1,000 单元 / 月** | **2,000 单元 / 月**（支持后台长跑 + 高阶 GPU） |
| **Google Flow 创作积分** | — | **1,000 积分 / 月** | **10,000 积分 / 月** | **25,000 积分 / 月**（含 0 积分 Veo Lite 档） |
| **YouTube Premium 家庭组** | 无 | 无 | 视地区捆绑 | **包含（含 YT Music）** |

> [!IMPORTANT]
> **新手 \$300 赠金 vs Ultra 开发者赠金的关键边界**：
> - **GCP 新手欢迎赠金（\$300 / 90 天）** **不可用于 Gemini API / Vertex AI**，适合单独建一个 `development` 项目跑主机、Cloud Run、数据库与对象存储。
> - **AI Pro / Ultra 开发者月度赠金（\$10–\$100）** **全品类通吃（含 Gemini API、AI Studio、Vertex AI、Maps、Firebase 与 GCP）**，应单独绑定在 `antigravity` 这类 AI 集成项目上，与 \$300 计算项目物理隔离。

---

## 3. 四大领域多接口选型决策表

| 领域 | 可选接口 / 工具 | 适用场景 | 核心优缺点与配置入口 |
| :--- | :--- | :--- | :--- |
| **GCP 基础设施** | `gcloud` CLI + Budget v1 API + Cloud Run | 云主机、对象存储、容器批处理、成本熔断 | 拆分为「常年免费宿主 + \$300 计算池 + Ultra AI 池 + 无账单沙盒」；详见 [02-gcp-governance-and-cloud-run.md](./references/02-gcp-governance-and-cloud-run.md) |
| **Workspace（办公自动化）** | ① Agent 内置插件（`gmail`/`gdrive` 等）<br>② `gws`（`@googleworkspace/cli` 开源版）<br>③ `gwscli`（Google 官方二进制版）<br>④ Apps Script / Service Account | ① Agent 日常对话直接用<br>② 个人全接口 + **直接发邮件** + Forms/Keep<br>③ 企业防呆护栏（**仅建草稿不发信**）<br>④ 定时/后台无人工干预 | 详见 [03-workspace-interfaces-matrix.md](./references/03-workspace-interfaces-matrix.md) |
| **Colab 云算力** | `google-colab-cli`（`uv tool install`） | 无头执行训练、大模型 Hugging Face 零本地流量直传 Drive | 复用 `google-colab-cli` keyring 凭据 + `32 MiB` 内存分块直传；模板见 [stream-hf-to-gdrive.py](./templates/stream-hf-to-gdrive.py) |
| **Labs 多媒体与浏览器** | ① 官方 `gemini-api` SDK（`veo-3.1`）<br>② `chrome_devtools` MCP（外部真 Chrome）<br>③ 内置 `browser` 子代理（隔离沙盒 / 注册 `chrome_devtools` 后自动升级外接真 Chrome） | ① 批量/程序化生成视频/图片<br>② 复用订阅积分或操作已登录后台<br>③ 公开网页/无登录态测试 | 详见 [04-colab-labs-and-browser-ops.md](./references/04-colab-labs-and-browser-ops.md) 与 [05-security-tradeoffs-and-design-notes.md](./references/05-security-tradeoffs-and-design-notes.md) |

---

## 4. 合规与安全红线（严禁触碰）

1. **严禁使用第三方野生 `flowcli` / `gflow-cli` / `google-flow-cli`**：此类工具通过逆向网页私有接口或提取 Cookie 刷 Google Flow 订阅额度，违反 Google 服务条款，极易连带封禁绑定 Gmail / 云盘 / GCP 的主号。
2. **严禁程序化代点 Google 账号登录授权页（`accounts.google.com`）**：OAuth 同意屏幕必须由用户在真实浏览器中亲自点击确认；CLI 仅负责在本地监听回调并弹出标签页。
3. **GCP 必须先加硬锁再开付费接口**：未使用的 `generativelanguage.googleapis.com` / `aiplatform.googleapis.com` 保持禁用并设置 `0` 额度 `Spend Cap`，避免 API Key 误调用烧光额度。

---

- **4. 按需参考文档与脚本索引**：
  - [01-google-one-tiers-and-credits.md](./references/01-google-one-tiers-and-credits.md)：会员权益明细、赠金抵扣规则与 **GCP Always Free 8 件套**标准清单
  - [02-gcp-governance-and-cloud-run.md](./references/02-gcp-governance-and-cloud-run.md)：GCP 多项目分层治理、`Spend Cap`、95% 自动停机熔断器与 Cloud Run 模板
  - [03-workspace-interfaces-matrix.md](./references/03-workspace-interfaces-matrix.md)：Workspace 4 种接口详细配置、`gws` 个人 `@gmail.com` 10 权限登录命令与 PowerShell 转义坑
  - [04-colab-labs-and-browser-ops.md](./references/04-colab-labs-and-browser-ops.md)：Colab 无头直传、Labs 合规路线、以及 `chrome_devtools` **模式 A（主浏览器单次确认）vs 模式 B（独立目录 `9223` 永久 0 弹窗）**
  - [05-security-tradeoffs-and-design-notes.md](./references/05-security-tradeoffs-and-design-notes.md)：Google 出厂安全锁底层逻辑、`browser` 子代理自动升级机制、合规边界（`gws` vs 野生 `flowcli`）
  - 脚本与模板：[bootstrap-google-suite.ps1](./scripts/bootstrap-google-suite.ps1)、[bootstrap-google-suite.sh](./scripts/bootstrap-google-suite.sh)、[mcp-config.example.json](./templates/mcp-config.example.json)、[spend-caps-and-budgets.ps1](./templates/spend-caps-and-budgets.ps1)、[stream-hf-to-gdrive.py](./templates/stream-hf-to-gdrive.py)
