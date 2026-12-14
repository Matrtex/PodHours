---
applyTo: "server/**,clients/web/**,clients/desktop/**"
---

# Web Workbench, React, Electron & Python Server Rules

- **Categorized `server/web/` Layout**: Only `index.html`, `manifest.webmanifest`, `sw.js`, `robots.txt`, and `sitemap.xml` may live directly in `server/web/`. Place all stylesheets in `server/web/styles/`, JS modules in `server/web/scripts/` (plus `locales/` and `vendor/`), catalog data in `server/web/data/`, and images/SVGs in `server/web/images/`.
- **Formatting & Naming**: Follow `.prettierrc.json` (2-space indent, single quotes in JS/JSX, double quotes in CSS, semicolons always, LF) and `pyproject.toml` (`ruff format`, 4-space indent, 120-char line length). Use `const`/`let`, `kebab-case` filenames (`PascalCase.jsx` for React components), concise Simplified Chinese comments with 1-line module headers, and keep logic files `<= 600` lines.
- **Clean URLs & Asset Hashing**: `server/leaderboard.py` rewrites `/assets/...` references to `/assets/v-<hash>/...` for immutable caching while serving Clean URL routes (`/report`, `/catalog`, `/tools`, `/leaderboard`). Update `ASSET_PATH` and `clients/desktop/main.cjs` `assetRoute` if any new asset subdirectory is ever introduced.
- **Strict CSP Compatibility**: Never introduce inline `<script>`/`<style>` blocks or external CDN fetches in HTML/JS.
- **Database Hygiene**: Never commit `leaderboard.sqlite3` or test DB files. Use `tempfile.TemporaryDirectory` during local testing.
- **Build & Sync**: After editing `clients/web/src/`, run `npm run build` inside `clients/web/`. After updating `server/web/`, sync HarmonyOS (`node clients/harmonyos/scripts/sync-web-assets.mjs`) and miniapps (`python tools/sync_light_clients.py`), then run `python tools/check_repo.py`.
