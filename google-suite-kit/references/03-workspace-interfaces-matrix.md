# Google Workspace 四大接口对比与个人号 OAuth 避坑指南

## 1. 四种接入方式全景对比

| 维度 | 方案 A：Agent 内置插件（`gmail`/`gdrive` 等） | 方案 B：`gws`（`@googleworkspace/cli` 开源动态发现版） | 方案 C：`gwscli`（Google 官方二进制 MCP 版） | 方案 D：Apps Script / Service Account |
| :--- | :--- | :--- | :--- | :--- |
| **定位** | 沙盒托管，开箱即用 | Google Workspace 开发者团队开源 REST CLI | Google 官方一线闭源二进制，走 `*mcp.googleapis.com` | 定时云端脚本 / 域内服务账号 |
| **需要自建 GCP 凭证？** | **不需要**（平台托管注入） | 需要（OAuth Desktop Client） | 需要（OAuth Desktop Client 且需勾选 `AI-powered agent`） | 需要（GAS 脚本或企业域委派） |
| **支持服务数量** | 6 大核心（Gmail/Drive/Docs/Sheets/Slides/Calendar） | **18+ 个**（多出 Forms、Keep、Meet、Classroom、Apps Script 等） | 9 个（含 Chat、Tasks、People） | 视脚本/API 而定 |
| **Gmail 直接发信** | **支持**（`gmail mutate send`） | **支持**（全量 REST 接口无阉割） | **不支持**（故意砍掉发送与永久删除，仅支持 `create_draft` 建草稿） | 个人号匿名 Web App 调 `GmailApp` 约 24h 后易被风控 `403` |
| **最佳适用场景** | Antigravity 沙盒内日常对话 | 本机独立终端/外部脚本、需直接发邮件或操作 Forms/Keep/Apps Script | 给第三方 AI 工具挂强安全护栏（只准建草稿、按单命令渐进授权） | 企业 Google Workspace 域内无人值守服务 |

---

## 2. `gws` 个人 `@gmail.com` 账号无报错配置全流程

### 第 1 步：批量开启 12 项核心 Workspace API（免费）

```powershell
gcloud services enable `
  drive.googleapis.com gmail.googleapis.com docs.googleapis.com `
  sheets.googleapis.com slides.googleapis.com calendar-json.googleapis.com `
  tasks.googleapis.com people.googleapis.com forms.googleapis.com `
  script.googleapis.com meet.googleapis.com classroom.googleapis.com `
  --project=<PROJECT_ID> --quiet
```

### 第 2 步：配置 Google Auth Platform（两个必踩的坑）

1. **同意屏幕与测试白名单（防 `403 Access blocked`）**：
   - 打开 `https://console.cloud.google.com/auth/overview?project=<PROJECT_ID>`，选择 **External（外部）**。
   - 打开 `https://console.cloud.google.com/auth/audience?project=<PROJECT_ID>`，在 **Test users** 点击 **Add users**。
   - **关键细节**：输入邮箱后**必须按 `Enter` 生成邮箱标签（显示 `1 / 100`）再点 `Save`**，否则仅填入文本框直接点保存会保存为 `0 users`！
2. **创建桌面端 OAuth 客户端与下载 JSON**：
   - 打开 `https://console.cloud.google.com/auth/clients?project=<PROJECT_ID>` → **Create Client** → **Desktop app**（若后续也想给 `gwscli` 共用，顺便勾选 **Use this client for an AI-powered agent**）。
   - **关键细节**：旧版已存在的 Secret 在页面关闭后 Google 会隐藏下载入口；若找不到 **Download JSON**，进入客户端详情页 → **Information and summary** → **Add client secret** 新建一条密钥即可立即点 **Download JSON**。
   - 将下载的 JSON 放到：
     - Windows：`C:\Users\<USER>\.config\gws\client_secret.json`
     - macOS / Linux：`~/.config/gws/client_secret.json`

### 第 3 步：精准授权个人号支持的 10 项读写 Scope（防 `400 invalid_scope`）

不要直接跑无参数的 `gws auth login` 全选（会带入仅限付费企业域的 Admin/Chat/Vault 权限导致个人 `@gmail.com` 报错 `400 invalid_scope`），直接执行：

```bash
gws auth login --scopes "https://www.googleapis.com/auth/drive,https://www.googleapis.com/auth/gmail.modify,https://www.googleapis.com/auth/documents,https://www.googleapis.com/auth/spreadsheets,https://www.googleapis.com/auth/presentations,https://www.googleapis.com/auth/calendar,https://www.googleapis.com/auth/tasks,https://www.googleapis.com/auth/contacts,https://www.googleapis.com/auth/forms.body,https://www.googleapis.com/auth/script.projects"
```

> [!TIP]
> **Windows PowerShell 传 JSON 参数必看**：PowerShell 调用 `.cmd` 包装脚本时会自动剥离单引号内的双引号，传 `--params` 时必须给内部双引号加反斜杠转义：
> ```powershell
> gws auth status
> gws gmail users getProfile --params '{\"userId\":\"me\"}'
> gws drive files list --params '{\"pageSize\": 5}'
> ```

---

## 3. 若改用 `gwscli` 的两个补充说明

1. `/auth/overview/personal` 向导只会列出带有 `personal-mode` 标签的新建项目，**不会显示已有的标准 GCP 项目**；复用已有项目请直接走标准 `https://console.cloud.google.com/auth/clients?project=<PROJECT_ID>`。
2. `gwscli` 还需要额外启用配套的 `*mcp.googleapis.com` 服务（`drivemcp`、`gmailmcp`、`docsmcp`、`sheetsmcp`、`slidesmcp`、`calendarmcp`、`tasksmcp`、`chatmcp`），本地安装后运行 `gwscli auth setup --oauth_client_file=...` 与 `gwscli auth login --bundle=readonly`。
