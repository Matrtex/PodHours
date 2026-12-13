## 变更摘要 / Summary

请简述本次 PR 解决的问题、新增的功能或优化范围。
Please briefly describe what this PR fixes, adds, or improves.

- 关联 Issue / Related Issue: `#`

---

## 涉及平台 / Affected Platforms

- [ ] Apple (iOS / iPadOS / macOS / watchOS)
- [ ] Android / Wear OS
- [ ] Desktop (Windows / Linux Electron)
- [ ] Web / Server (`server/web` / Python backend)
- [ ] Device Catalog / Assets (`Shared/headphones_catalog.json` / icons)
- [ ] Docs / Localization / CI (`.github` / `docs` / `README`)

---

## 合规与自检清单 / Checklist

- [ ] **非商用确认 / Non-Commercial Compliance**：所有修改符合本仓库 [Non-Commercial License](../LICENSE)（严禁任何形式商用）。
- [ ] **隐私边界 / Privacy Boundary**：未上传或泄露原始 Apple Health XML/ZIP 健康导出数据，仅本机解析；排行榜同步保持自愿原则。
- [ ] **多语言同步 / Localization**：如涉及 UI 文案，已同步更新 Apple `.lproj`（33 种语言）或 Web `i18n.js`（11 种语言）及文档索引。
- [ ] **本地验证 / Local Verification**：
  - [ ] 已运行 `python tools/check_repo.py`
  - [ ] 若改动前端 JS，已确认语法与核心交互正常（无控制台报错）
  - [ ] 若改动 Swift/Kotlin，已遵守版本兼容要求（例如 iOS 16 `#available` 守卫）
