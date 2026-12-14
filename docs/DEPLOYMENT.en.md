# Web Workbench & Leaderboard Deployment Guide

Language / 语言: [简体中文](DEPLOYMENT.md) | **English**

The PodHours Web workbench and opt-in public leaderboard are served together by a lightweight Python WSGI service (`server/leaderboard.py`). Static assets and the device catalog live in `server/web/`, while public leaderboard scores (nicknames and period minute totals only) are stored in a local SQLite database.

---

## 1. Instant 10-Second Local Preview

With **Python 3.11+** installed, run this command from the repository root and visit `http://127.0.0.1:8765/` (uses a temporary SQLite file that cleans up on exit):

```bash
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"
```

---

## 1.5 Serverless Static Hosting via GitHub Pages

You can also serve the entire client-side workbench directly from **GitHub Pages** without maintaining a server:

- **Static Exporter**: `tools/build_pages.py` bundles `server/web/` into a self-contained static site with `assets/`, `404.html`, and pre-rendered clean-URL entry directories (`/import`, `/report`, `/catalog`, `/tools`, `/leaderboard`). It reads GitHub Pages' actual `base_path` (either `/PodHours-PodsStats` or root `/` for custom domains) and rewrites asset URLs, links, and `podhours-base-path` routing automatically.
- **Automated Workflow**: [.github/workflows/pages.yml](../.github/workflows/pages.yml) deploys automatically whenever `server/web/**`, `tools/build_pages.py`, or releases update. Once a custom domain (`podhours.daipai.dev`) is set in GitHub `Settings → Pages`, `configure-pages` automatically switches builds to root `/` and updates `canonical` and `sitemap.xml`.
- **Two Ways to Pair `https://podhours.daipai.dev/` with the Leaderboard Backend**:
  1. **Option A (Cloudflare Enterprise Origin Rule / Worker Path Split)**: Point `podhours.daipai.dev` CNAME to `matrtex.github.io`, add a 1st-level `podhours-api.daipai.dev -> VPS IP` (Cloudflare Free Universal SSL only covers 1st-level `*.daipai.dev`), and route `/api/*` and `/healthz` back to `podhours-api.daipai.dev`;
  2. **Option B (Pure DNS Fallback — Ready on Cloudflare Free Plan)**: Add 1st-level `podhours-api.daipai.dev -> VPS IP` running updated `server/leaderboard.py` (with `PODHOURS_CORS_ORIGINS` enabled); when same-origin `/api/` returns `404/405`, the frontend and desktop client automatically fall back to `https://podhours-api.daipai.dev`.

Preview the root custom-domain GitHub Pages bundle locally:

```bash
python tools/build_pages.py --output _site --site-origin https://podhours.daipai.dev --api-origin https://podhours.daipai.dev --api-fallback https://podhours-api.daipai.dev
```

---

## 2. Self-Hosting on Linux (`systemd` + Gunicorn + Reverse Proxy)

### 1. Prepare Directory & Pinned Dependencies
Copy `server/leaderboard.py`, `server/requirements.txt`, and `server/web/` onto the server (e.g., `/opt/podhours-leaderboard/`), then create an isolated virtual environment:

```bash
cd /opt/podhours-leaderboard
python3 -m venv .venv
.venv/bin/python -m pip install --require-hashes --only-binary=:all: -r requirements.txt
chmod -R a+rX /opt/podhours-leaderboard/web
```

### 2. Configure `systemd`
Install the provided service template [server/podhours-leaderboard.service](../server/podhours-leaderboard.service) and bind to localhost in `/etc/podhours-leaderboard.env`:

```bash
sudo cp server/podhours-leaderboard.service /etc/systemd/system/
echo 'PODHOURS_BIND=127.0.0.1:8767' | sudo tee /etc/podhours-leaderboard.env
sudo systemctl daemon-reload
sudo systemctl enable --now podhours-leaderboard
```

The default SQLite path is `/var/lib/podhours-leaderboard/leaderboard.sqlite3`. Verify the local upstream port responds cleanly:

```bash
curl -fsS http://127.0.0.1:8767/healthz
# Expected: {"status": "ok"}
```

> If your reverse proxy runs inside Docker and connects to the host, bind `PODHOURS_BIND` to the Docker bridge gateway IP instead of `0.0.0.0` so port `8767` is never exposed directly to the public internet.

### 3. HTTPS Reverse Proxy (Caddy or Nginx)

**Option A — Caddy (automatic TLS)**

```caddyfile
podhours.example.com {
    encode zstd gzip
    request_body {
        max_size 1KB
    }
    reverse_proxy 127.0.0.1:8767
}
```

**Option B — Nginx**

```nginx
server {
    listen 443 ssl http2;
    server_name podhours.example.com;

    # ssl_certificate ...
    # ssl_certificate_key ...

    client_max_body_size 16k;

    location / {
        proxy_pass http://127.0.0.1:8767;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

---

## 3. Smoke Tests & Live SQLite Backup

### Verify Deployed Endpoints
```bash
curl -fsS https://podhours.example.com/healthz
curl -fsS https://podhours.example.com/api/v2/periods
curl -fsS https://podhours.example.com/api/v2/board/month
curl -fsSI https://podhours.example.com/assets/app.js
```

`/healthz` should return `ok`, `/api/v2/*` routes return JSON with `Cache-Control: no-store`, and static files support conditional `ETag` + `304 Not Modified` caching.

### Hot Online SQLite Backup
Never wipe `/var/lib/podhours-leaderboard/` during static upgrades. Run an online SQLite backup while the service keeps running:

```bash
db=/var/lib/podhours-leaderboard/leaderboard.sqlite3
sudo install -d -m 0700 /var/backups/podhours
backup=$(sudo mktemp /var/backups/podhours/leaderboard-XXXXXXXX.sqlite3)
sudo sqlite3 -readonly "$db" '.timeout 5000' ".backup '$backup'"
sudo sqlite3 -readonly "$backup" 'PRAGMA quick_check;' 'SELECT COUNT(*) FROM all_entries;'
```

---

## 4. Quick Troubleshooting

| Symptom | Where to Check |
| --- | --- |
| Domain still serves old HTML or wrong site | Query `127.0.0.1:8767` directly to verify origin version; if origin is new, purge CDN cache or check DNS origin IP. |
| Assets or device images return `404` | Verify read permissions (`chmod -R a+rX /opt/podhours-leaderboard/web`) and check for missing `device-photos/` uploads. |
| `503 database_unavailable` | Inspect `sudo journalctl -u podhours-leaderboard -n 50 --no-pager` for SQLite file or directory ownership issues. |
| `409 period_changed` on submit | Submission crossed a UTC day/week/month boundary; refresh leaderboard period metadata and retry. |
