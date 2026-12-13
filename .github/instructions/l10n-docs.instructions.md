---
applyTo: "README.md,docs/**,*.md,PodsStats/*.lproj/**"
---

# Documentation & Localization Rules

- **Bilingual GitHub Documentation**: All community files, issue templates, release descriptions, and documentation summaries (`README.md`, `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, `RELEASE_NOTES.md`, `.github/ISSUE_TEMPLATE/`, `TODO.md`, `docs/`) should maintain accurate **Simplified Chinese + English** support (alongside localized README editions in `docs/readme/`).
- **11-Language Web Sync**: Keep Web UI keys synchronized across `server/web/locale.js`, `locale-fun.js`, and `locale-extra.js` covering `zh-CN`, `zh-TW`, `en`, `ja`, `ko`, `fr`, `de`, `es`, `pt-BR`, `ru`, and `ar`.
- **33-Language Apple Sync**: Ensure every `"key" = "value";` entry across all 33 `PodsStats/*.lproj/Localizable.strings` files strictly matches key-value syntax (properly escaped quotes and trailing semicolons) with natural translations.
- **License Consistency**: Never describe original repository code or contributions as MIT-licensed; consistently reference `Non-Commercial License` (`LICENSE`, strict prohibition of commercial use) while preserving third-party component notices in `THIRD_PARTY_LICENSES.md`.
- **Release Notes Formatting**: Keep top-level version headers in `RELEASE_NOTES.md` strictly as `## PodsStats X.Y.Z` so `tools/extract_release_notes.py` cleanly extracts bilingual `### 中文 / ### English` blocks per release.
