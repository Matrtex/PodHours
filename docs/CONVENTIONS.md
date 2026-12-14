# PodHours / PodsStats 项目工程与代码规范

> 本规范与仓库根目录 [AGENTS.md](../AGENTS.md)、[.editorconfig](../.editorconfig)、[.prettierrc.json](../.prettierrc.json)、[pyproject.toml](../pyproject.toml) 以及自动门禁 [tools/check_repo.py](../tools/check_repo.py) 保持严格一致。

## 1. 仓库目录分类规范

根目录统一收敛为 6 大顶层小写目录，任何新模块或文件必须按职责归位，禁止平铺在根目录或大目录顶层：

```text
.
├── apple/                          # Apple 全端原生工程（XcodeGen 管理）
│   ├── PodsStats/                  # iOS / iPadOS 主程序
│   │   ├── App/                    # 入口、主框架、偏好、权限、L10n、Intents、高刷与更新
│   │   ├── Models/                 # 核心统计引擎、数据模型与本地目录模型
│   │   ├── Services/               # HealthKit、导出解析、蓝牙电量、天气、备份、诊断与榜单
│   │   ├── Theme/                  # 液态玻璃主题、通用控件、节日与动效
│   │   ├── Views/                  # 按四大标签页分目录：Overview / Stats / Devices / Settings
│   │   └── Resources/              # Assets.xcassets、Entitlements、PrivacyInfo 与 34 语 .lproj
│   ├── Shared/                     # 跨 Apple 端共享代码（Audio / Catalog / Insights / Security / System）
│   ├── PodsStatsPlatform/          # macOS & visionOS 原生客户端
│   ├── PodsStatsWatch/             # watchOS 伴侣端
│   ├── PodsStatsWidgets/           # 桌面小组件与灵动岛
│   ├── Config/                     # macOS / visionOS Entitlements
│   ├── OfflineModel/               # 本地 llama.cpp 推理桥接
│   └── Tests/                      # 统计引擎独立回归测试
├── clients/                        # 非 Apple 平台客户端
│   ├── android/                    # 纯原生 Android（零 WebView）：主端 / shared / lite / wear
│   ├── desktop/                    # Windows / Linux Electron 封装
│   ├── harmonyos/                  # HarmonyOS NEXT ArkTS Stage 模型工程
│   └── web/                        # React 19 + Vite 前端源码工程
├── miniapps/                       # 小程序与轻应用
│   ├── wechat/                     # 微信小程序主源码（多端唯一手改源）
│   ├── alipay/                     # 自动派生的支付宝小程序（勿手改）
│   ├── douyin/                     # 自动派生的抖音小程序（勿手改）
│   ├── quickapp/                   # 安卓快应用联盟（Quick App）
│   └── harmonyos-atomic/           # 鸿蒙元服务（Atomic Service）
├── server/                         # 服务端与 Web 静态工作台
│   ├── leaderboard.py              # Python WSGI 静态托管、排行榜与版本代理
│   ├── releases.py                 # GitHub Releases 在线代理与缓存
│   └── web/                        # Web 静态产物（仅 5 个根入口 + styles/scripts/data/images）
├── tools/                          # 构建、同步、打包与自动化门禁脚本
└── docs/                           # 多语言 README、使用/构建/部署/规范文档与展示截图
```

## 2. 命名与大小写规范

- **目录命名**：除 `apple/` 内遵循 Xcode Target / Swift 分组使用 `PascalCase` 外，全仓目录一律使用 `lowercase` 或 `kebab-case`。
- **Swift**：文件与类型 `PascalCase`，变量、属性、函数与常量 `camelCase`；解码外部 `snake_case` JSON 必须使用 `enum CodingKeys: String, CodingKey`，禁止把 `snake_case` 暴露到 Swift 属性名上。
- **Java (Android)**：类与文件名 `PascalCase`，方法与字段 `camelCase`，静态常量 `UPPER_SNAKE_CASE`，包名全小写；避免含糊缩写（如 `IntCb` 应写为 `IntCallback`）。
- **JavaScript / React / CSS**：
  - Web 模块与 CSS 文件统一 `kebab-case`；React 组件文件与组件名统一 `PascalCase`，自定义 Hook 使用 `useXxx`；
  - 统一使用 `const` / `let`（禁止新增 ES5 `var`），变量/函数 `camelCase`，全局常量 `UPPER_SNAKE_CASE`；
  - CSS 类名与自定义属性统一 `kebab-case`。
- **Python**：文件名与函数/变量统一 `snake_case`，类名 `PascalCase`，常量 `UPPER_SNAKE_CASE`。

## 3. 格式化、换行与文件行数约束

- **统一换行符**：全仓文本文件强制 `LF`（`\n`）与 UTF-8（无 BOM），行尾无多余空格，文件结尾保留单个换行符（由 `.editorconfig`、`.gitattributes` 与 `check_repo.py` 强制校验）。
- **统一缩进**：
  - `4 空格`：Swift、Java、Python、Gradle、C++；
  - `2 空格`：JS、JSX、CJS、MJS、CSS、HTML、JSON、YAML、ETS、UX、WXML/WXSS。
- **一键格式化命令**：
  ```bash
  # 格式化 Python（server/ 与 tools/）
  ruff format server tools && ruff check server tools

  # 格式化 JS / JSX / CJS / MJS / CSS
  npx --yes prettier@3.5.3 --write "server/web/scripts/*.js" "server/web/styles/*.css" "server/web/sw.js" "clients/web/**/*.{js,jsx,mjs}" "clients/desktop/*.cjs" "clients/harmonyos/scripts/*.mjs" "miniapps/wechat/**/*.js" "miniapps/quickapp/src/common/*.js"
  ```
- **单文件行数红线**：业务源码文件不得超过 **600 行**，超出前必须按职责拆分为独立模块。

## 4. 代码注释规范

- 所有代码注释统一使用**简体中文**（保留必要英文技术术语如 HealthKit、WebGPU、NPU、CSP 等）。
- 每个业务源码文件顶部具备 1 行简明职责注释：
  - Swift / JS / JSX / CJS / MJS / ETS：`// 模块职责说明。`
  - Java：主类上方 `/** 模块职责说明。 */`
  - Python：模块首行 `"""模块职责说明。"""`
- 注释聚焦“为什么这样实现”（平台限制、兼容策略、隐私边界、非直观计算），禁止无意义英文注释、废话注释与花哨分割线。

## 5. 自动门禁与多端联动流程

提交代码前，按修改涉及的模块执行同步与全量校验：

```bash
# 1. 如改动 clients/web/src/，重新构建并预渲染首页
cd clients/web && npm run build && cd ../..

# 2. 如改动 server/web/ 或 miniapps/wechat/，同步鸿蒙离线资源与轻应用派生
node clients/harmonyos/scripts/sync-web-assets.mjs
python tools/sync_light_clients.py
python tools/build_miniapp_targets.py

# 3. 必跑仓库全量静态检查与规范门禁
python tools/check_repo.py
```
