# PodHours / PodsStats 项目强制开发规范（AGENTS.md）

本文件为本仓库常驻生效的工程与代码规范，所有贡献者与 AI 代理在新增、修改或重构任何代码时**必须严格遵守**，严禁破坏目录边界、命名大小写、格式化标准与门禁校验。

---

## 一、目录分类铁律（严禁根目录或大目录平铺）

仓库根目录仅允许存在以下 6 个业务顶层目录（全小写）与标准项目根文件（`project.yml`、`README.md`、`AGENTS.md`、`.editorconfig`、`.prettierrc.json`、`pyproject.toml` 等）：

| 顶层目录 | 职责与内部结构 |
| --- | --- |
| `apple/` | Apple 全端原生工程（内部目录遵循 Xcode PascalCase 惯例）：`PodsStats/{App,Models,Services,Theme,Views/{Overview,Stats,Devices,Settings},Resources}`、`Shared/{Audio,Catalog,Insights,Security,System}`、`PodsStatsPlatform/`、`PodsStatsWatch/`、`PodsStatsWidgets/`、`Config/`、`OfflineModel/`、`Tests/`。**禁止在 `apple/PodsStats/` 与 `apple/Shared/` 根部直接平铺 `.swift` 文件。** |
| `clients/` | 非 Apple 客户端（全小写）：`android/`（纯原生主端 + `shared/` + `lite/` + `wear/`，严禁任何 WebView）、`desktop/`（Electron）、`harmonyos/`（ArkTS Stage 模型）、`web/`（React 19 + Vite 源码）。 |
| `miniapps/` | 全部小程序与轻应用（全小写）：`wechat/`（微信小程序主源码）、`alipay/` 与 `douyin/`（由 `tools/build_miniapp_targets.py` 自动派生，**禁止手改**）、`quickapp/`（安卓快应用）、`harmonyos-atomic/`（鸿蒙元服务）。 |
| `server/` | Python 排行榜/版本代理服务（`leaderboard.py`、`releases.py`）与静态网页工作台 `server/web/`。`server/web/` 根部**仅允许 5 个站点入口文件**（`index.html`、`manifest.webmanifest`、`sw.js`、`robots.txt`、`sitemap.xml`）和 **4 个子目录**：`styles/`、`scripts/`（含 `locales/`、`vendor/`）、`data/`、`images/`（含 `device-photos/`）。 |
| `tools/` | 构建、同步、打包与静态门禁脚本（全小写 `snake_case`）。 |
| `docs/` | 多语言 README（`docs/readme/`）、使用/部署/构建/规范手册与展示截图（`docs/images/`）。 |

> 严禁将临时运行产物（如 `leaderboard.sqlite3`、`.log`、`dist/`、`_site/`、`dist-pages/`）遗留在仓库工作区。

---

## 二、文件与标识符命名规范（严格区分大小写）

| 语言 / 模块 | 目录名 | 文件名 | 类型 / 组件 | 变量 / 函数 | 常量 |
| --- | --- | --- | --- | --- | --- |
| **Swift (`apple/`)** | `PascalCase` | `PascalCase.swift` | `PascalCase` | `camelCase` | `camelCase`（禁止直接暴露 `snake_case` JSON 字段，必须使用 `CodingKeys` 映射） |
| **Java (`clients/android/`)** | `lowercase` | `PascalCase.java` | `PascalCase` | `camelCase` | `UPPER_SNAKE_CASE`（禁止无意义缩写如 `IntCb`） |
| **React JSX (`clients/web/src/`)** | `lowercase` | 组件 `PascalCase.jsx`，Hook `camelCase.js` | `PascalCase` | `camelCase` | `UPPER_SNAKE_CASE` |
| **Web JS / Electron / 小程序** | `kebab-case` | `kebab-case.js` / `.cjs` / `.mjs` | `PascalCase` | `camelCase`（禁止新增 ES5 `var`） | `UPPER_SNAKE_CASE` |
| **CSS (`server/web/styles/`)** | `lowercase` | `kebab-case.css` | 类名 / 变量 `kebab-case` | — | `--kebab-case` |
| **Python (`server/`, `tools/`)** | `lowercase` | `snake_case.py` | `PascalCase` | `snake_case` | `UPPER_SNAKE_CASE` |
| **ArkTS (`harmonyos*`)** | `lowercase` | `PascalCase.ets` / `camelCase.ets` | `PascalCase` | `camelCase` | `UPPER_SNAKE_CASE` |

---

## 三、统一代码格式与文件体积红线

1. **统一配置为准**：必须遵守 `.editorconfig`、`.gitattributes`、`.prettierrc.json` 与 `pyproject.toml`：
   - 全仓文本源码强制 **UTF-8 + LF（`\n`）换行符 + 末尾单换行 + 无行尾空格**；
   - **缩进**：Swift / Java / Python / Gradle / C++ 为 **4 空格**；JS / JSX / CJS / MJS / CSS / HTML / JSON / YAML / ETS / UX 为 **2 空格**；
   - **JS / JSX / CSS**：单引号（CSS 用双引号）、**句尾统一加分号**、120 列宽、CSS 规则多行展开禁止压缩为单行。
2. **标准格式化命令**：
   - 前端 / 桌面 / 小程序：`npx --yes prettier@3.5.3 --write <目标文件>`
   - Python：`ruff format server tools && ruff check server tools`
3. **单文件体积红线**：所有业务源码文件（Swift / Java / Python / JS / JSX / CJS / MJS / ETS / UX）**严禁超过 600 行**（不含打包生成物、多语言词典与三方 vendor）；超过时必须按职责合理拆分模块。

---

## 四、中文注释规范

1. **语言统一**：新写与修改的代码注释必须使用**简体中文**（保留必要英文技术术语如 API、HealthKit、WebGPU、NPU），禁止残留无意义英文注释或过时注释。
2. **文件头说明**：每个业务源码文件顶部必须有 1 行简洁准确的中文职责说明：
   - Swift / JS / JSX / CJS / MJS / ETS：文件首行 `// 简明模块职责说明。`
   - Java：主类声明上方使用标准 `/** 简明职责说明。 */` Javadoc
   - Python：模块首行使用 `"""简明职责说明。"""` docstring
3. **精炼克制**：仅在复杂算法、平台兼容性守卫、隐私边界或反直觉决策处加简短注释，禁止复述显而易见代码的废话注释，禁止装饰性分割线注释（如 `// ======`）。

---

## 五、跨端硬约束与提交前必跑门禁

1. **Apple Target 隔离**：改动 `apple/Shared/` 必须同步核查 `project.yml` 中 `PodsStatsWatch`、`PodsStatsWidgets`、`PodsStatsMac` 与 `PodsStatsVision` 的白名单文件列表；最低系统兼容 **iOS 16.0 / watchOS 10.0 / macOS 14.0 / visionOS 1.0**。
2. **隐私与非商用边界**：原始健康数据严禁离开本机；示例数据（`sampleMode`）严禁提交榜单；严禁引入广告、收费、第三方统计 SDK 或改变 `LICENSE` 非商用条款。
3. **衍生产物同步**：
   - 修改 `clients/web/src/` 后必须运行 `npm run build`（同步产出 `server/web/scripts/react-*.js` 与 `server/web/index.html`）；
   - 修改 `server/web/` 后同步执行 `node clients/harmonyos/scripts/sync-web-assets.mjs` 与 `python tools/sync_light_clients.py`；
   - 修改 `miniapps/wechat/` 后必须执行 `python tools/build_miniapp_targets.py` 派生更新 `miniapps/alipay/` 与 `miniapps/douyin/`。
4. **提交前强制门禁**（零报错方可视为完成）：
   ```bash
   python tools/check_repo.py
   ```
   发版前必须带上期望版本号校验：
   ```bash
   python tools/check_repo.py --expected-version X.Y.Z
   ```
