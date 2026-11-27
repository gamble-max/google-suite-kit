# Google Colab、Labs 多媒体与外部 Chrome 双模式调试

## 1. Google Colab CLI（`google-colab-cli`）与零本地流量直传云盘

- **安装**：`uv tool install google-colab-cli`（生成 `colab` 可执行文件）。
- **核心用法**：
  - `colab login`：登录授权并把离线 OAuth 凭据存入系统 Keyring（服务名 `"google-colab-cli"`）。
  - `colab exec --timeout 0 -s <session_name> -f <script.py>`：在无头 Colab 运行时中直接执行 Python 脚本。
- **零本机流量大模型搬运范式**（模板见 [stream-hf-to-gdrive.py](../templates/stream-hf-to-gdrive.py)）：
  - 直接从 Hugging Face Hub 的 HTTPS 响应流读取 `32 MiB` 内存分块，并发 `PUT` 写入 Google Drive v3 Resumable Upload API（含 `X-Goog-User-Project: <PROJECT_ID>` 请求头与 `429` 退避），实现 **0 字节 Colab 磁盘占用、0 字节本机代理流量**。

---

## 2. Google Labs（Flow / Veo / Lyria / ImageFX / NotebookLM）合规路线

| 场景 | 推荐合规通道 | 严禁使用的通道 |
| :--- | :--- | :--- |
| **消耗 Google AI Pro/Ultra 网页订阅积分**（Flow 视频 `Veo 3.1 - Lite`、Flow Music、ImageFX） | **外部真实 Chrome（`chrome_devtools` MCP）** 按次交互生成并下载 | **严禁使用野生 `flowcli` / `gflow-cli` / `google-flow-cli`**（逆向私有接口抠 Cookie 易触发风控封禁主号） |
| **代码化 / 批量生成视频或图片** | 官方 **`gemini-api` / `google-genai` SDK**（`veo-3.1` / `imagen`），走 GCP 赠金或独立 API Key | — |

---

## 3. 内置 `browser` 子代理 vs `chrome_devtools` MCP，以及“免每次点允许调试”方案

### 两者的本质区别

| 对比项 | 内置 `browser` 子代理（`webview_browser`） | 外部 `chrome_devtools` MCP |
| :--- | :--- | :--- |
| **浏览器内核** | Agent 内置的**独立隔离沙盒浏览器** | 直接连接你桌面上**正在运行的真实 Google Chrome** |
| **登录态 / Cookie** | **无登录态**（空白账号，需要每次重新登录、过 2FA/验证码） | **完全复用你平时已登录的 Google / GitHub / GCP 等所有账号与插件** |
| **适用场景** | 访问公开文档、本地 `localhost` 前端页面测试 | 需要已登录态的操作（GCP 控制台、Google Flow、已登录后台） |

### 为什么用 `--autoConnect` 每次开浏览器会弹一次“Allow debugging?”？

- **常驻服务下不是“每一步都弹”，而是“每次重启 Chrome 后第一次连弹 1 下”**。
- 弹窗来源是 **Chrome 136+ 浏览器自身的源码级安全策略**：只要远程调试连接的是你**日常默认的用户数据目录**（Windows 下 `%LOCALAPPDATA%\Google\Chrome\User Data`），Chrome 就会强制弹窗让本人点一次 **Allow**，防止后台恶意程序静默偷读主浏览器 Cookie。

### 双模式配置选择（见 [mcp-config.example.json](../templates/mcp-config.example.json)）

- **模式 A：`--autoConnect`（默认，复用主 Chrome）**：
  1. 在主 Chrome 地址栏打开 `chrome://inspect/#remote-debugging`，勾选允许远程调试。
  2. `mcp_config.json` 中 `args` 为 `["<chrome-devtools-mcp.js>", "--autoConnect"]`。
  3. 每次重启 Chrome 后首次连接点一次 **Allow**，之后整个会话永久免确认。
- **模式 B：`--browserUrl=http://127.0.0.1:9223`（永久 0 弹窗，专用独立 Chrome 目录）**：
  1. 用独立目录启动专用 Chrome 快捷方式（端口 `9223` 与日常主 Chrome `9222` 彻底错开互不冲突，首次登录一次 Google 账号后 Cookie 永久保留）：
     ```powershell
     "C:\Program Files\Google\Chrome\Application\chrome.exe" --remote-debugging-port=9223 --user-data-dir="$HOME\.chrome-agent-profile" --no-first-run --no-default-browser-check
     ```
  2. `mcp_config.json` 中 `args` 改为 `["<chrome-devtools-mcp.js>", "--browserUrl=http://127.0.0.1:9223"]`。
  3. 因为使用的是**非默认独立目录**，Chrome 不会弹出“Allow debugging?”确认框，实现 **100% 永久零弹窗自动化**。
