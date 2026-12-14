---
applyTo: "README.md,docs/**,*.md,apple/PodsStats/Resources/*.lproj/**"
---

# Documentation & Localization Rules

- **Bilingual GitHub Documentation**: All community files, issue templates, release descriptions, and documentation (`README.md`, `CONTRIBUTING.md`, `PRIVACY.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, `RELEASE_NOTES.md`, `.github/ISSUE_TEMPLATE/`, `TODO.md`, `docs/`) must maintain accurate **Simplified Chinese + English** support (alongside localized README editions in `docs/readme/`).
- **11-Language Web Sync**: Keep Web UI keys synchronized across `server/web/scripts/locales/base-messages.js`, `server/web/scripts/locales/*.js`, and `server/web/scripts/locale-fun.js` covering `zh-CN`, `zh-TW`, `en`, `ja`, `ko`, `fr`, `de`, `es`, `pt-BR`, `ru`, and `ar`.
- **33-Language Apple Sync**: Ensure every `"key" = "value";` entry across all 33 `apple/PodsStats/Resources/*.lproj/Localizable.strings` files strictly matches key-value syntax (validated automatically by `tools/check_repo.py`).
- **License Consistency**: Never describe original repository code or contributions as MIT-licensed; consistently reference `Non-Commercial License` (`LICENSE`) while preserving third-party notices in `THIRD_PARTY_LICENSES.md`.
- **Release Notes Formatting**: Keep top-level version headers in `RELEASE_NOTES.md` strictly as `## PodsStats X.Y.Z` so `tools/extract_release_notes.py` cleanly extracts bilingual release blocks.
