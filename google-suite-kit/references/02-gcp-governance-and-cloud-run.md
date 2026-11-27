# GCP 多项目分层治理、预算硬锁（Spend Cap）与 Cloud Run 架构

## 1. 四项目物理隔离范式

在同一个付费账单（最多可绑 5 个活跃项目）下，推荐按“免费 / 计算赠金 / AI 赠金 / 免费沙盒”拆分为 4 类项目：

1. **`free-host`（常年免费宿主 + 告警中枢）**：绑定付费账单，只放 Always Free 8 件套与轻量预算熔断接收器。
2. **`development`（计算与存储主力池）**：绑定付费账单，承载 **\$300 新手欢迎赠金**（90 天），用于高配开发机、Cloud SQL、大型容器构建。
3. **`antigravity`（AI 与集成专属池）**：绑定付费账单，承载 **Google AI Pro/Ultra 月度开发者赠金**（1 年有效期，支持 Gemini / Vertex / Maps / Firebase），同时挂载 `gws` OAuth 客户端与 Cloud Run 弹性微服务。
4. **`ai-free-sandbox`（无账单沙盒）**：**不绑定任何账单**，仅用于生成 Google AI Studio 免费层测试 Key，物理杜绝误扣赠金。

---

## 2. 双重防刷保护：官方 `Spend Cap` + 95% 自动停机熔断器

### 第一重：Budget v1 `Spend Cap`（按服务硬封顶）

- 对**当前不打算使用的付费 AI 接口**（例如暂无 API 需求时的 `generativelanguage.googleapis.com`、`aiplatform.googleapis.com`、`discoveryengine.googleapis.com`）：
  1. 用 `gcloud services disable` 保持关闭状态；
  2. 通过 Cloud Billing Budget API 创建按服务过滤的预算，并将 **`Spend Cap` 设为 `0`**（或对应赠金池上限，如 `780 HKD` / `2340 HKD`）。

### 第二重：95% 预算自动停机熔断器（Pub/Sub → Cloud Run）

- Budget 告警配置 `50%`、`80%`、`90%`、`95%`、`100%` 阈值并推送至 Pub/Sub 主题。
- Cloud Run 熔断器服务收到 **≥ 95%** 告警后，自动执行：
  - **停止**项目中所有运行中的 Compute Engine 虚拟机与 Cloud SQL 数据库实例（切断持续按小时计费源）；
  - **完整保留** Cloud Storage 对象存储桶与虚拟机磁盘（只停机、不删数据）。

---

## 3. Cloud Run 弹性无服务器模板（Scale-to-Zero）

- **私有 HTTP 微服务（Service）**：`min-instances=0`，`--no-allow-unauthenticated`（强制 IAM 身份令牌调用，仅授权本人账号）。调用方式：
  ```powershell
  $idToken = (& gcloud auth print-identity-token --quiet).Trim()
  Invoke-RestMethod -Method POST -Uri "https://<SERVICE_URL>/run" -Headers @{ Authorization = "Bearer $idToken"; "Content-Type" = "application/json" } -Body '{"task":"ping"}'
  ```
- **分片批处理任务（Job）**：利用 `CLOUD_RUN_TASK_INDEX` 与 `CLOUD_RUN_TASK_COUNT` 环境变量并行分片执行，跑完自动退出零费用。

---

## 4. `gcloud` CLI 跨环境避坑清单

- **非交互参数**：Agent 调度 `gcloud` 时始终加上 `--quiet`；列表查询务必带 `--limit=20` 与 `--format=json(...)` 防止输出刷爆上下文；过滤多值时用精确逗号列表 `--filter="config.name=(a,b,c)"`。
- **Windows `bq.cmd` 报错 `Error retrieving auth credentials from gcloud`**：必须保证 `gcloud` 的 `bin` 目录就在当前进程 `PATH` 中。
- **Windows `gcloud cloud-shell ssh --quiet` 卡死**：Cloud Shell 每次分配随机端口，`plink.exe` 会弹出未知主机指纹确认；可在 `lib/surface/cloud_shell/ssh.py` 的 `--quiet` 分支注入 `putty_force_connect=True`，或在交互终端先连接一次确认指纹。
