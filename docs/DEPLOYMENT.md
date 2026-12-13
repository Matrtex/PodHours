# 网页端与排行榜部署指南

语言 / Language: **简体中文** | [English](DEPLOYMENT.en.md)

PodHours 网页版和公开排行榜共用一个轻量 Python 服务（`server/leaderboard.py`）：`server/web/` 下放所有前端页面与设备目录，Python 服务同时托管静态资源和 `/api/` 接口，排行榜只往本机一个 SQLite 数据库写昵称和分钟总数。

---

## 一、本地 10 秒运行预览

只要电脑装了 **Python 3.11 或更新版本**，在仓库根目录直接跑下面这行命令，浏览器打开 `http://127.0.0.1:8765/` 就能完整体验（用的是系统临时数据库，关掉即清理，不污染仓库）：

```bash
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"
```

---

## 一之二、通过 GitHub Pages 免服务器托管静态工作台

如果你希望直接用 **GitHub Pages** 提供免运维静态入口，仓库已内置自动打包与部署支持：

- **构建脚本**：`tools/build_pages.py` 会将 `server/web/` 全套资源复制到静态站点目录（保留 `assets/` 路径与相对资源引用），并为 `/import`、`/report`、`/catalog`、`/tools`、`/leaderboard` 生成实体入口与 `404.html`，同时按 GitHub Pages 实际 `base_path`（项目子路径 `/PodHours-PodsStats` 或自定义域名根路径 `/`）自动改写站内链接和 Clean URL 路由。
- **自动部署工作流**：[.github/workflows/pages.yml](../.github/workflows/pages.yml) 在修改网页前端或发布新版本时自动触发，使用官方 `configure-pages` + `deploy-pages` 部署到 GitHub Pages（无需手改分支配置；若绑了自定义域名会自动切换至根路径）。
- **排行榜跨域联动**：静态站点的健康解析、本机 AI、设备目录与耳机工具 100% 在浏览器本地完成；公开排行榜接口请求会携带 `Bearer` 凭证定向发往主站 API（默认 `https://podhours.daipai.dev`）。自建后端通过环境变量 `PODHOURS_CORS_ORIGINS`（默认已允许 `https://matrtex.github.io` 与 `https://podhours.daipai.dev`）即可为 `/api/` 和 `/healthz` 安全开放 CORS 响应头。

本地模拟 GitHub Pages 子路径导出：

```bash
python tools/build_pages.py --output _site --base-path /PodHours-PodsStats --site-origin https://matrtex.github.io --api-origin https://podhours.daipai.dev
```

---

## 二、部署到自己的 Linux 服务器

线上推荐使用 `systemd` + `Gunicorn` + 反向代理（Nginx 或 Caddy）。

### 1. 准备程序目录与依赖
把仓库里的 `server/leaderboard.py`、`server/requirements.txt` 和整个 `server/web/` 放到服务器目录（例如 `/opt/podhours-leaderboard/`），建立虚拟环境并装好依赖：

```bash
cd /opt/podhours-leaderboard
python3 -m venv .venv
.venv/bin/python -m pip install --require-hashes --only-binary=:all: -r requirements.txt
chmod -R a+rX /opt/podhours-leaderboard/web
```

### 2. 配置 systemd 守护服务
仓库已经提供了现成模板 [server/podhours-leaderboard.service](../server/podhours-leaderboard.service)。默认把数据库存在 `/var/lib/podhours-leaderboard/leaderboard.sqlite3`，环境变量放在 `/etc/podhours-leaderboard.env`（只需写一行指定监听地址，比如 `PODHOURS_BIND=127.0.0.1:8767`）：

```bash
sudo cp server/podhours-leaderboard.service /etc/systemd/system/
echo 'PODHOURS_BIND=127.0.0.1:8767' | sudo tee /etc/podhours-leaderboard.env
sudo systemctl daemon-reload
sudo systemctl enable --now podhours-leaderboard
```

验证服务是否正常跑在本地端口：

```bash
curl -fsS http://127.0.0.1:8767/healthz
# 正常应返回: {"status": "ok"}
```

> 如果你的反代跑在 Docker 容器里连宿主机，只需把 `PODHOURS_BIND` 改成宿主机在 Docker 网桥的地址（例如 `172.18.0.1:8767`）即可，切勿直接对公网裸露 8767 端口。

### 3. 配置 HTTPS 反向代理（选 Caddy 或 Nginx）

**方案 A：用 Caddy（自动签证书）**

```caddyfile
podhours.example.com {
    encode zstd gzip
    request_body {
        max_size 1KB
    }
    reverse_proxy 127.0.0.1:8767
}
```

**方案 B：用 Nginx**

```nginx
server {
    listen 443 ssl http2;
    server_name podhours.example.com;

    # 按你自己的 SSL 证书路径填写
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

## 三、上线检查与数据库备份

### 上线后顺手核对这几个接口

```bash
curl -fsS https://podhours.example.com/healthz
curl -fsS https://podhours.example.com/api/v2/periods
curl -fsS https://podhours.example.com/api/v2/board/month
curl -fsSI https://podhours.example.com/assets/app.js
```

确认 `/healthz` 返回 `ok`，周、月、年榜与 `/api/v2/insights` 均返回 JSON。首页与静态资源首次请求返回 `200` 和 `ETag`，携带匹配的 `If-None-Match` 再次访问返回 `304`。反向代理需保留校验标头。榜单、健康检查和错误响应使用 `Cache-Control: no-store`。

### 在线安全备份 SQLite（不用停机）

升级替换文件时注意**不要删 `/var/lib/podhours-leaderboard/`**。可用下面命令不停服热备一次榜单库并做完整性检验：

```bash
db=/var/lib/podhours-leaderboard/leaderboard.sqlite3
sudo install -d -m 0700 /var/backups/podhours
backup=$(sudo mktemp /var/backups/podhours/leaderboard-XXXXXXXX.sqlite3)
sudo sqlite3 -readonly "$db" '.timeout 5000' ".backup '$backup'"
sudo sqlite3 -readonly "$backup" 'PRAGMA quick_check;' 'SELECT COUNT(*) FROM all_entries;'
```

---

## 四、常见问题快速排查

| 现象 | 首先看哪里 |
| --- | --- |
| 打开域名看到的还是老版本或别站页面 | 先用 `curl` 直连源站 `127.0.0.1:8767` 看版本是否已更新；如果源站对了而公网没变，检查 Cloudflare / CDN 的 DNS 回源 IP 和缓存设置。 |
| 页面骨架出来了但图片/样式全 404 | 确认 `/opt/podhours-leaderboard/web/` 目录权属可读（`chmod -R a+rX`），且没少传文件。 |
| 报错 `503 database_unavailable` | 看一眼服务日志 `sudo journalctl -u podhours-leaderboard -n 50 --no-pager`，多半是数据库路径或权限不可写。 |
| 提交榜单报错 `409 period_changed` | 刚好赶上 UTC 跨日或跨周/月切换，刷新榜单重新获取周期边界后再点提交即可。 |

返回 [项目首页](../README.md) · [English Deployment Guide](DEPLOYMENT.en.md)
