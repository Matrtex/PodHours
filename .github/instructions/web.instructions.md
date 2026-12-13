---
applyTo: "server/**"
---

# Web Workbench & Python Leaderboard Rules

- **Clean URLs & Asset Hashing**: `server/leaderboard.py` rewrites `/assets/...` references inside HTML and JS modules to `/assets/v-<hash>/...` for immutable caching while serving Clean URL routes (`/report`, `/catalog`, `/tools`, `/leaderboard`). Never hardcode hostnames or bypass hashed asset resolution.
- **Strict CSP Compatibility**: `server/leaderboard.py` serves a strict `Content-Security-Policy` (`default-src 'none'; script-src 'self'; style-src 'self'; ...`). Never introduce inline `<script>`/`<style>` blocks or external CDN fetches in HTML/JS.
- **Database Hygiene**: Never commit `leaderboard.sqlite3` or test DB files inside `server/`. Use temporary directories (`tempfile.TemporaryDirectory`) when running local tests.
- **Holiday & Snow Effects**: Keep the 15 festival palettes in `holidays.css`, offline multi-calendar calculation and Canvas animations in `holidays.js`, and state wiring in `appearance.js`. Always mark decorative inline/injected `<svg>` nodes `aria-hidden="true"` and provide accessible labels on interactive controls.
- **Leaderboard Privacy**: Only real imported Health exports (when `sampleMode === false`) can update leaderboard rankings, and background auto-sync must run strictly when the user has both enrolled (`podhours.rank.credential`) and explicitly enabled `#ranking-auto-sync`.
- **Validation**: Verify JS modules with `node --check server/web/*.js`, Python syntax, and `python tools/check_repo.py`.
