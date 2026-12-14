# 贡献指南 / Contributing Guide

简体中文 | English

---

## 简体中文

感谢你考虑为 **PodHours / PodsStats** 贡献代码、设备目录数据、多语言翻译或问题反馈！

### 1. 重要合规前置（严禁任何形式商用）
在提交任何 Pull Request 之前，请确认你理解并遵守本仓库的 [Non-Commercial License](LICENSE)：
- 本项目原创部分与跨端扩展代码**严格禁止任何形式的商业使用**（包括但不限于收费分发、内购变现、商业广告、SaaS 托管销售或闭源商业捆绑）。
- 切勿向仓库或 Issue 提交受商业版权保护、未获透明使用许可的图片或专有 SDK。
- 所有健康数据设计均恪守「本机解析、仅在主动参榜时上传周期分钟统计」原则。

### 2. 开发与提交流程
1. **分叉并创建分支**：从 `main` 拉取最新代码，按主题创建分支（如 `feat/catalog-sony-xm6` 或 `fix/web-a11y-focus`）。
2. **局部修改原则**：遵循 [项目工程与代码规范](docs/CONVENTIONS.md) 与根目录 [AGENTS.md](AGENTS.md)——Swift 共享核心在 `apple/Shared/`，注意各 Apple Target 的编译成员隔离与 iOS 16 `#available` API 守卫；Web 资源位于 `server/web/`。
3. **运行静态自检**：
   ```bash
   python tools/check_repo.py
   ```
   该脚本会验证多端版本号一致、全部 JS/Python 语法、`device-photos.json`/`device-specs.json`/`headphone-models.txt` 完整性以及 iOS `Localizable.strings` 格式。
4. **多语言与文档同步**：
   - 如调整界面文案，请同步维护 `apple/PodsStats/Resources/*.lproj/Localizable.strings` 或 `server/web/scripts/locale*.js` 与 `i18n.js`。
   - 如新增公开文档或 Issue 表单选项，请保持中文与英文同步更新（若变更 `feedback.yml` 的 `kind` 选项，请同步检查 `apple/Shared/System/FeedbackSupport.swift` 与 `server/web/scripts/feedback.js` 的精确映射）。
5. **Commit 与 PR 规范**：提交信息推荐使用 Conventional Commits（如 `feat: ...`、`fix: ...`、`docs: ...`），并在 PR 模板中勾选自检清单。

---

## English

Thank you for helping improve **PodHours / PodsStats**! Contributions covering bug fixes, audio catalog updates, accessibility, localization, and documentation are warmly welcomed.

### 1. Non-Commercial License & Privacy Rules
Before opening a pull request, please make sure your contribution complies with our [Non-Commercial License](LICENSE) and privacy design:
- **Strictly Non-Commercial**: Original code and modifications in this repository are restricted to personal, educational, academic, and non-commercial use. Do not submit commercial SDKs or license-incompatible assets.
- **Privacy by Design**: Apple Health `export.xml` / `export.zip` and HealthKit details must remain strictly local on-device / in-browser; only opt-in period minute totals and user nicknames may be sent to the leaderboard backend.
- **Catalog Media Rules**: Only add original or permissively licensed transparent device artwork with complete provenance metadata in `server/web/data/device-photos.json`.

### 2. Development Workflow
1. Branch from `main` using a clear topic name (e.g., `fix/leaderboard-refresh` or `feat/catalog-new-model`).
2. Follow platform boundaries (see [`.github/copilot-instructions.md`](.github/copilot-instructions.md) and `.github/instructions/*.instructions.md` for architecture, target membership, and iOS 16 compatibility notes).
3. Always run the repository verification script before pushing:
   ```bash
   python tools/check_repo.py
   ```
   This validates unified cross-platform versions, JavaScript/Python syntax, the 1,777-model audio catalog integrity, and iOS `.strings` formatting.
4. Keep bilingual consistency across `.github` templates/workflows, `docs/*.md` / `docs/*.en.md`, and keep `apple/Shared/System/FeedbackSupport.swift` + `server/web/scripts/feedback.js` matched if `feedback.yml` options change.
5. Complete the PR checklist when submitting your pull request against `main`.
