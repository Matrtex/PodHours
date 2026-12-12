# 网页与排行榜部署

PodHours 使用同一个 WSGI 服务提供网页、静态资源和排行榜 API。`server/web/` 与 `leaderboard.py` 放在同一目录，共用站点根路径。Apple 健康导出文件由浏览器在本机解析。只有用户确认参榜时，服务器才接收公开昵称和各 UTC 周期的汇总分钟数。

## 本地预览

需要 Python 3.11 或更新版本。应用使用 Python 标准库和支持窗口函数的 SQLite。Windows、macOS 或 Linux 都可在仓库根目录运行以下命令，浏览器打开 `http://127.0.0.1:8765/`。预览使用独立的临时数据库，退出时清理。

```sh
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"
```

Linux 上可以用生产同款 Gunicorn 预览。以下命令也从仓库根目录执行。

```bash
cd server
python3 -m venv .venv
.venv/bin/python -m pip install --require-hashes --only-binary=:all: -r requirements.txt
export PODHOURS_DB="$(mktemp -d)/leaderboard.sqlite3"
.venv/bin/python leaderboard.py
.venv/bin/gunicorn --bind 127.0.0.1:8765 --workers 2 --threads 2 \
  --timeout 15 --no-control-socket leaderboard:application
```

## Linux 服务

生产主机需要 Linux、systemd、Python 3.11 或更新版本及 HTTPS 反向代理。按仓库内的 [systemd 单元](../server/podhours-leaderboard.service) 部署时，使用以下路径。

| 路径或配置 | 用途 |
| --- | --- |
| `/opt/podhours-leaderboard/` | 放置 `leaderboard.py`、`requirements.txt` 和完整的 `web/` 目录 |
| `/opt/podhours-leaderboard/.venv/` | 项目的 Python 虚拟环境，按 `requirements.txt` 安装并校验依赖 |
| `/etc/podhours-leaderboard.env` | 单元要求的环境文件。同主机代理时写入 `PODHOURS_BIND=127.0.0.1:8767` |
| `PODHOURS_DB` | 应用读取的 SQLite 路径。单元默认使用 `/var/lib/podhours-leaderboard/leaderboard.sqlite3` |
| `StateDirectory=podhours-leaderboard` | 由 systemd 管理，让 `DynamicUser` 可写数据库目录及 WAL 文件 |

在 `/opt/podhours-leaderboard` 创建虚拟环境并执行 `.venv/bin/python -m pip install --require-hashes --only-binary=:all: -r requirements.txt`。将单元安装到 `/etc/systemd/system/` 并写好环境文件后启动。单元会先初始化数据库，再启动 Gunicorn。

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now podhours-leaderboard
sudo systemctl status podhours-leaderboard --no-pager
curl -fsS http://127.0.0.1:8767/healthz
```

容器中的反向代理需要把 `PODHOURS_BIND` 改成容器可达的宿主机私有地址，并让代理转发到该地址。端口只供反向代理访问。

## 域名与反向代理

当前公网入口为 `https://podhours.daipai.dev/`，由新源站 `161.118.236.71` 的 Nginx 转发给 `127.0.0.1:8767`。公网 TLS 由现有的 443 入口转交给本机 `10444`，PodHours 有单独的 `server_name` 配置。当前 App 源码使用新域的 `/api/v2/`。已安装旧 IPA 的排行榜仍依赖旧域。

以下 Caddy 示例使用同主机监听。新域名代理根路径，`/assets/`、`/api/` 和 `/healthz` 也由同一服务响应。旧域名将网页入口跳到新域名，并为已安装的 App 保留原 API 地址。将示例合入现有站点块，避免重复声明域名。

```caddyfile
podhours.example.com {
    reverse_proxy 127.0.0.1:8767
}

legacy.example.com {
    handle /podhours/api/* {
        uri strip_prefix /podhours
        reverse_proxy 127.0.0.1:8767
    }

    @podhours_web path /podhours /podhours/
    handle @podhours_web {
        redir https://podhours.example.com/ 308
    }
}
```

对外启用前，用 `caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile` 检查配置，并确认目标域名的 DNS、站点匹配和 TLS 证书。代理转发旧 API 时需保留原 HTTP 方法和 `Authorization` 标头。网页资源和接口使用根路径，因此网页入口应部署在新域名的 `/`。

## 部署读回

以下命令只读取状态。将示例主机名换成实际域名。

```bash
curl -fsS https://podhours.example.com/healthz
curl -fsS https://podhours.example.com/api/v2/periods
curl -fsS https://podhours.example.com/api/v2/board/week
curl -fsS https://podhours.example.com/api/v2/board/month
curl -fsS https://podhours.example.com/api/v2/board/year
curl -fsSI https://podhours.example.com/assets/app.js
curl -fsSI https://legacy.example.com/podhours
curl -fsS https://legacy.example.com/podhours/api/v2/board/month
curl -fsS https://legacy.example.com/podhours/api/v1/board
```

`/healthz` 应返回 `{"status":"ok"}`。三个榜单接口都应返回包含 `period` 和 `entries` 的 JSON，空榜的 `entries` 为 `[]`。旧网页入口应跳转到新域名，旧 API 应直接返回 JSON。最后在浏览器打开公网首页，确认展示的是 PodHours，网页能加载资源并切换榜单。

## SQLite 备份

数据库存放在 systemd 管理的状态目录。更新应用文件时保留该目录。应用开启 WAL，使用 SQLite 的 `.backup` 在线备份，再对备份做读回。

```bash
db=/var/lib/podhours-leaderboard/leaderboard.sqlite3
sudo install -d -m 0700 /var/backups/podhours
backup=$(sudo mktemp /var/backups/podhours/leaderboard-XXXXXXXX.sqlite3)
sudo sqlite3 -readonly "$db" '.timeout 5000' ".backup '$backup'"
sudo sqlite3 -readonly "$backup" 'PRAGMA quick_check;' 'SELECT COUNT(*) FROM all_entries;'
```

完整性检查应返回 `ok`，行数用于核对备份范围。备份含用户公开昵称、周期汇总和凭据哈希，保存到受限目录。恢复前先在独立位置核对副本。恢复时停止服务，保留当前库的一份备份，用 SQLite 恢复到配置的数据库，再启动服务并重复部署读回。

## 常见故障

| 现象 | 检查项 |
| --- | --- |
| 根域返回其他网站或 API 返回 HTML | 核对 DNS、反向代理站点匹配和源站地址，分别回读 `/` 和 `/api/v2/periods` |
| 公网连接重置或出现云厂商拦截页 | 检查域名接入、备案状态和 TLS，结合源站的本地 `/healthz` 区分站点与网络故障 |
| 旧客户端收到 404 | 确认反代只剥离 `/podhours`，上游仍能收到 `/api/v1/…` 或 `/api/v2/…` |
| 首页是简版榜单或资源返回 404 | 核对 `web/index.html` 与静态文件是否按原目录部署。资源路径见 `server/leaderboard.py` 的 `ASSET_PATH` 和 `ASSET_TYPES` |
| HTTP 503 `database_unavailable` | 检查 `PODHOURS_DB` 是否指向预期库，状态目录是否可写，数据库是否初始化。查看 `sudo journalctl -u podhours-leaderboard -n 100 --no-pager` |
| 参榜写入返回 409 `period_changed` | UTC 周期已变化。重新请求周期并按新边界重新汇总后提交 |
