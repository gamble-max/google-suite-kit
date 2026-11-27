# Google One 会员档位、赠金边界与 GCP 常年免费 8 件套清单

## 1. Google One 各档位核心福利明细

| 维度 | Free | Google AI Pro (\$19.99/月) | Google AI Ultra 5x (\$99.99/月) | Google AI Ultra 20x (\$199.99/月) |
| :--- | :--- | :--- | :--- | :--- |
| **存储空间** | 15 GB | 5 TB | 20 TB | **30 TB**（含家庭组 5 人共享） |
| **Google Cloud 赠金** | \$0 | \$10 / 月 | \$40 / 月 | **\$100 / 月**（兑换入账后有效期 1 年） |
| **Colab 计算单元** | 免费配额 | 200 单元 / 月 | 1,000 单元 / 月 | **2,000 单元 / 月**（未用完按规则滚存 90 天 + 后台不中断运行 + 优先高阶 GPU） |
| **Google Flow 积分** | — | 1,000 / 月 | 10,000 / 月 | **25,000 / 月**（部分 `Veo Lite` 模型不扣积分） |
| **Google Maps API** | 基础免费 \$200/月等价额度（各 SKU 分级免费调用） | 同左 + 赠金兜底 | 同左 + 赠金兜底 | 同左 + \$100 赠金兜底 |
| **Antigravity / Gemini** | 基础体验 | 4x 额度 | 5x Pro 额度 | **20x Pro 额度** + 前沿模型优先访问 |

> [!NOTE]
> **为什么 Google AI Studio 里的免费额度（Free Tier）和 \$100 赠金不要混在一个项目里？**
> 一旦 GCP 项目绑定了付费账单（Billing Account），该项目创建的 Gemini API Key 会进入 **Pay-as-you-go** 计费层（先扣免费层或直接按量扣赠金）。若想同时保留“白嫖免费层测试 Key”，应单独留一个**未绑定任何账单的空壳 GCP 项目**专门生成免费层 Key。

---

## 2. 账单与赠金防坑要点

1. **升级付费账户的顶部横幅**：升级正式付费账单后，GCP 控制台顶部会出现 `"You are now incurring charges in your billing account ..."` 提示。这只是状态提醒，**并不代表银行卡已扣费**——只要总用量处于 Always Free 免费层或 Promotional Credits（迎新赠金 / Ultra 开发者赠金）覆盖范围内，实付净额（Total cost）始终为 `0.00`。
2. **新创建项目默认配额限制**：GCP 个人账号有项目总数配额限制；已删除的项目会进入 **30 天软删除保留期（`DELETE_REQUESTED`）**，期间仍占用项目创建配额。建议清理重复空壳项目并直接复用现有项目。

---

## 3. GCP 常年免费（Always Free）8 件套标准配置（统一落美西 `us-west1`）

为了确保 Always Free 资源**真正 0 元运行**，地区与规格必须严格对齐官方免费条件（仅 `us-west1`、`us-central1`、`us-east1` 适用免费计算实例）：

| 服务 | 推荐资源名示例 | 免费规格红线（严禁超标） |
| :--- | :--- | :--- |
| **Compute Engine** | `free-e2-micro` | `us-west1-b`，`e2-micro` 机型，**`30 GB` `pd-standard` 标准机械盘**（勿选 `pd-balanced`/`pd-ssd`），**网络层级选 `STANDARD`**（出站流量 1 GB/月免费，勿选 `PREMIUM`） |
| **Cloud Run** | `free-hello` | `us-west1`，`min-instances=0`（每月前 200 万次请求、18 万 vCPU 秒、36 万 GiB 秒免费） |
| **Cloud Storage** | `<project>-free-usw1` | **`us-west1` 单区域**（勿选 Multi-region），`STANDARD` 存储类，**关闭软删除（`softDeletePolicy=0`）**防隐性占用 5 GB 免费空间 |
| **Firestore** | `(default)` | `us-west1` Native Mode（确认 `freeTier: true`：1 GB 存储、每日 5 万次读 / 2 万次写） |
| **BigQuery** | `free_dataset` | `us-west1`（每月前 1 TB 查询 + 10 GB 存储免费） |
| **Pub/Sub** | `free-events` + `free-events-sub` | 每月前 10 GB 消息吞吐免费 |
| **Artifact Registry** | `free-docker` | `us-west1` Docker 仓库，**关闭漏洞扫描**（前 0.5 GB 存储免费） |
| **Secret Manager** | `free-secret-slot` | 前 6 个激活密钥版本免费 |
