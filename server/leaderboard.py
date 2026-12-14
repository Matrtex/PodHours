"""PodHours 轻量静态站点托管、匿名全球排行榜与版本代理 WSGI/HTTP 服务。"""

import gzip
import hashlib
import html
import json
import os
import re
import sqlite3
import threading
import unicodedata
from collections import OrderedDict
from contextlib import closing
from datetime import UTC, datetime, timedelta
from http import HTTPStatus
from pathlib import Path

try:
    from server import releases as release_proxy
except ImportError:
    import releases as release_proxy


DATABASE = Path(os.environ.get("PODHOURS_DB", "leaderboard.sqlite3"))
WEB_ROOT = Path(__file__).resolve().parent / "web"
VERSION_PREFIX = re.compile(r"^v-[0-9a-f]{10}/", re.ASCII)
ASSET_PATH = re.compile(
    r"/assets/(?:v-[0-9a-f]{10}/)?(?:(?:styles|scripts|scripts/locales|scripts/vendor|data|images|images/device-photos)/)?[A-Za-z0-9_-]+(?:\.[A-Za-z0-9_-]+)*",
    re.ASCII,
)
ASSET_TYPES = {
    ".css": "text/css",
    ".js": "text/javascript",
    ".json": "application/json",
    ".mjs": "text/javascript",
    ".png": "image/png",
    ".svg": "image/svg+xml",
    ".txt": "text/plain",
    ".webp": "image/webp",
}
SEO_FILES = {
    "/manifest.webmanifest": (WEB_ROOT / "manifest.webmanifest", "application/manifest+json"),
    "/robots.txt": (WEB_ROOT / "robots.txt", "text/plain"),
    "/sitemap.xml": (WEB_ROOT / "sitemap.xml", "application/xml"),
    "/sw.js": (WEB_ROOT / "sw.js", "text/javascript"),
}
WEB_PAGES = {"/", "/import", "/report", "/catalog", "/tools", "/leaderboard", "/downloads"}


def compute_asset_tag():
    digest = hashlib.sha256()
    if not WEB_ROOT.is_dir():
        return "v-0000000000"
    for item in sorted(WEB_ROOT.rglob("*")):
        if item.is_file():
            digest.update(item.relative_to(WEB_ROOT).as_posix().encode("utf-8"))
            digest.update(item.read_bytes())
    return f"v-{digest.hexdigest()[:10]}"


ASSET_TAG = compute_asset_tag()
# 允许可信静态站点（如 GitHub Pages 与主站/API 分离域名）只对公开接口与排行榜 API 发起跨源请求。
DEFAULT_CORS_ORIGINS = {
    "https://matrtex.github.io",
    "https://podhours.daipai.dev",
    "https://podhours-api.daipai.dev",
    "https://api.podhours.daipai.dev",
}
ALLOWED_CORS_ORIGINS = DEFAULT_CORS_ORIGINS | {
    origin.strip().rstrip("/") for origin in os.environ.get("PODHOURS_CORS_ORIGINS", "").split(",") if origin.strip()
}
WEB_POLICY = (
    "default-src 'none'; script-src 'self'; style-src 'self'; img-src 'self' blob:; "
    "font-src 'self'; worker-src 'self'; manifest-src 'self'; "
    "connect-src 'self' https: http://localhost:* http://127.0.0.1:*; "
    "base-uri 'none'; form-action 'self'; frame-ancestors 'none'"
)
TOKEN = re.compile(r"[A-Za-z0-9-]{64,88}", re.ASCII)
MAX_BODY = 1024
SCOPES = {"week": "周榜", "month": "月榜", "year": "年榜"}


class APIError(Exception):
    def __init__(self, status, code):
        self.status = status
        self.code = code


# 静态资源内存热缓存（按路径 + ETag + 是否 Gzip 索引），降低高频请求的磁盘 I/O 与重复压缩 CPU 消耗。
_STATIC_CACHE: OrderedDict[tuple[str, str, bool], bytes] = OrderedDict()
_STATIC_CACHE_LOCK = threading.Lock()
_STATIC_CACHE_MAX = 128
_COMPRESSIBLE_PREFIXES = (
    "text/",
    "application/javascript",
    "application/json",
    "application/manifest+json",
    "image/svg+xml",
    "application/xml",
)


def connect():
    database = sqlite3.connect(DATABASE, timeout=5)
    database.row_factory = sqlite3.Row
    database.execute("PRAGMA synchronous=NORMAL")
    database.execute("PRAGMA temp_store=MEMORY")
    database.execute("PRAGMA cache_size=-8000")
    return database


def initialize():
    with closing(connect()) as database, database:
        database.execute("PRAGMA journal_mode=WAL")
        database.execute(
            """CREATE TABLE IF NOT EXISTS entries (
                owner TEXT PRIMARY KEY,
                period TEXT NOT NULL,
                nickname TEXT NOT NULL,
                minutes INTEGER NOT NULL CHECK(minutes > 0)
            )"""
        )
        database.execute("CREATE INDEX IF NOT EXISTS board_order ON entries(period, minutes DESC, owner)")
        # 月榜保留既有表和接口，旧版和新版读取同一份数据。
        database.execute(
            """CREATE TABLE IF NOT EXISTS period_entries (
                owner TEXT NOT NULL, scope TEXT NOT NULL, period TEXT NOT NULL,
                nickname TEXT NOT NULL, minutes INTEGER NOT NULL CHECK(minutes > 0),
                PRIMARY KEY (owner, scope)
            )"""
        )
        database.execute(
            "CREATE INDEX IF NOT EXISTS period_order ON period_entries(scope, period, minutes DESC, owner)"
        )
        database.execute(
            """CREATE VIEW IF NOT EXISTS all_entries AS
               SELECT owner, 'month' AS scope, period, nickname, minutes FROM entries
               UNION ALL SELECT owner, scope, period, nickname, minutes FROM period_entries"""
        )


def owner_id(environ):
    kind, _, token = environ.get("HTTP_AUTHORIZATION", "").partition(" ")
    if kind.lower() != "bearer" or not TOKEN.fullmatch(token):
        raise APIError(401, "authorization_required")
    return hashlib.sha256(token.encode("ascii")).hexdigest()


def read_json(environ):
    if environ.get("CONTENT_TYPE", "").partition(";")[0].strip().lower() != "application/json":
        raise APIError(415, "json_required")
    try:
        size = int(environ.get("CONTENT_LENGTH") or "0")
    except ValueError:
        raise APIError(400, "invalid_body") from None
    if not 0 < size <= MAX_BODY:
        raise APIError(413 if size > MAX_BODY else 400, "invalid_body_length")
    try:
        return json.loads(environ["wsgi.input"].read(size))
    except (ValueError, UnicodeError, RecursionError):
        raise APIError(400, "invalid_body") from None


def checked_nickname(nickname):
    if not isinstance(nickname, str):
        raise APIError(400, "invalid_nickname")
    nickname = unicodedata.normalize("NFC", nickname).strip()
    if not 1 <= len(nickname) <= 24 or any(unicodedata.category(char) in {"Cc", "Cf", "Cs"} for char in nickname):
        raise APIError(400, "invalid_nickname")
    return nickname


def periods(now):
    day = now.replace(hour=0, minute=0, second=0, microsecond=0)
    week = day.isocalendar()
    return {
        "week": (f"{week.year:04d}-W{week.week:02d}", day - timedelta(days=day.weekday())),
        "month": (now.strftime("%Y-%m"), day.replace(day=1)),
        "year": (now.strftime("%Y"), day.replace(month=1, day=1)),
    }


def checked_minutes(result, period, start, now, minimum):
    if not isinstance(result, dict) or set(result) != {"period", "minutes"}:
        raise APIError(400, "invalid_body")
    if result["period"] != period:
        raise APIError(409, "period_changed")
    elapsed = int((now - start).total_seconds() // 60)
    minutes = result["minutes"]
    if type(minutes) is not int or not minimum <= minutes <= elapsed:
        raise APIError(400, "invalid_minutes")
    return minutes


def board(database, period, scope):
    rows = database.execute(
        """SELECT RANK() OVER (ORDER BY minutes DESC) AS rank, nickname, minutes
           FROM all_entries WHERE scope = ? AND period = ? ORDER BY minutes DESC, owner LIMIT 100""",
        (scope, period),
    )
    return {"period": period, "entries": [dict(row) for row in rows]}


def cloud_insights(database, all_periods):
    summaries = {}
    for scope, (period, _) in all_periods.items():
        # 只聚合当前公开榜单。少于 10 条时只显示人数，避免把单个条目当成群体参考。
        row = database.execute(
            """WITH ordered AS (
                   SELECT minutes, ROW_NUMBER() OVER (ORDER BY minutes) AS position,
                          COUNT(*) OVER () AS size
                   FROM all_entries WHERE scope = ? AND period = ?
               )
               SELECT COUNT(*) AS participants,
                      CASE WHEN COUNT(*) >= 10 THEN ROUND(AVG(minutes), 1) END AS averageMinutes,
                      CASE WHEN COUNT(*) >= 10 THEN AVG(CASE WHEN position IN ((size + 1) / 2, (size + 2) / 2)
                                                            THEN minutes END) END AS medianMinutes,
                      CASE WHEN COUNT(*) >= 10 THEN MAX(CASE WHEN position = (9 * size + 9) / 10
                                                            THEN minutes END) END AS p90Minutes
               FROM ordered""",
            (scope, period),
        ).fetchone()
        summaries[scope] = {"period": period, **dict(row)}
    return {"periods": summaries}


def member(database, owner, period, scope):
    row = database.execute(
        """SELECT nickname, minutes,
           (SELECT COUNT(*) + 1 FROM all_entries AS others WHERE others.scope = current.scope
            AND others.period = current.period AND others.minutes > current.minutes) AS rank
           FROM all_entries AS current WHERE owner = ? AND scope = ? AND period = ?""",
        (owner, scope, period),
    ).fetchone()
    return {"period": period, "entry": dict(row) if row else None}


def save_result(database, scope, period, owner, nickname, minutes):
    if scope == "month":
        database.execute("DELETE FROM entries WHERE period < ? OR (owner = ? AND ? = 0)", (period, owner, minutes))
        if minutes:
            database.execute(
                """INSERT INTO entries(owner, period, nickname, minutes) VALUES (?, ?, ?, ?)
                   ON CONFLICT(owner) DO UPDATE SET period=excluded.period,
                   nickname=excluded.nickname, minutes=excluded.minutes""",
                (owner, period, nickname, minutes),
            )
        return
    database.execute(
        "DELETE FROM period_entries WHERE scope = ? AND (period < ? OR (owner = ? AND ? = 0))",
        (scope, period, owner, minutes),
    )
    if minutes:
        database.execute(
            """INSERT INTO period_entries(owner, scope, period, nickname, minutes) VALUES (?, ?, ?, ?, ?)
               ON CONFLICT(owner, scope) DO UPDATE SET period=excluded.period,
               nickname=excluded.nickname, minutes=excluded.minutes""",
            (owner, scope, period, nickname, minutes),
        )


def board_page(data, scope):
    rows = "".join(
        f"<tr><td>{row['rank']}</td><td>{html.escape(row['nickname'])}</td>"
        f"<td>{row['minutes'] // 60} h {row['minutes'] % 60} min</td></tr>"
        for row in data["entries"]
    )
    if not rows:
        rows = '<tr><td colspan="3" class="empty">暂无参榜记录</td></tr>'
    navigation = "".join(
        f'<a href="?{key}"{" aria-current=page" if key == scope else ""}>{label}</a>' for key, label in SCOPES.items()
    )
    return f"""<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>PodHours 聆听排行榜</title>
<style>
body{{font:16px -apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif;line-height:1.5;margin:0;color:#101f22;background:radial-gradient(circle at 80% 10%,rgba(8,122,105,.12),transparent 55%),#eef3f6;min-height:100vh}}
main{{max-width:740px;margin:auto;padding:42px 20px}}
h1{{font-size:1.9rem;margin:0 0 6px;letter-spacing:-.02em}}
p{{margin:0 0 22px;color:#4b5e63;font-size:.92rem}}
nav{{display:inline-flex;gap:4px;padding:4px;margin-bottom:18px;border-radius:9999px;background:rgba(255,255,255,.7);border:1px solid rgba(255,255,255,.88);box-shadow:0 6px 18px rgba(24,44,56,.06)}}
nav a{{padding:6px 16px;border-radius:9999px;text-decoration:none;color:#4b5e63;font-size:.9rem;font-weight:550}}
nav a[aria-current="page"]{{background:#087a69;color:#fff}}
.card{{overflow:hidden;border-radius:22px;background:rgba(255,255,255,.72);backdrop-filter:blur(24px);border:1px solid rgba(255,255,255,.9);box-shadow:0 12px 32px rgba(24,44,56,.08)}}
table{{width:100%;table-layout:fixed;border-collapse:collapse}}
th,td{{padding:13px 18px;text-align:left;border-bottom:1px solid rgba(18,42,44,.08);overflow-wrap:anywhere}}
th{{font-size:.82rem;color:#4b5e63;background:rgba(18,42,44,.035)}}
tr:last-child td{{border-bottom:0}}
th:first-child{{width:16%}}th:last-child{{width:30%;text-align:right}}td:last-child{{text-align:right;font-variant-numeric:tabular-nums;font-weight:600}}
.empty{{color:#4b5e63;text-align:center;padding:30px 12px}}
</style></head><body><main><h1>PodHours 聆听排行榜</h1>
<p>{data["period"]} · UTC {SCOPES[scope]} · 由参与者自报</p>
<nav aria-label="榜单周期">{navigation}</nav>
<div class="card"><table><thead><tr><th scope="col">排名</th><th scope="col">昵称</th><th scope="col">聆听时长</th></tr></thead>
<tbody>{rows}</tbody></table></div></main></body></html>"""


def route(environ):
    method = environ["REQUEST_METHOD"]
    path = environ["PATH_INFO"]
    now = datetime.now(UTC)
    all_periods = periods(now)
    scope = "month"
    endpoint = path
    for prefix in ("/api/v2/board/", "/api/v2/entry/"):
        if path.startswith(prefix):
            endpoint, scope = prefix, path[len(prefix) :]
            break
    if path == "/":
        query = environ.get("QUERY_STRING", "")
        scope = query if query in SCOPES else "month"
    read_only = {
        "/",
        "/healthz",
        "/api/v1/board",
        "/api/v2/board/",
        "/api/v2/entry/",
        "/api/v2/periods",
        "/api/v2/insights",
        "/api/v2/releases",
    }
    write_methods = {"/api/v1/entry": {"GET", "PUT", "DELETE"}, "/api/v2/entry": {"PUT", "DELETE"}}
    if (endpoint not in read_only and endpoint not in write_methods) or scope not in SCOPES:
        raise APIError(404, "not_found")
    if method not in write_methods.get(endpoint, {"GET", "HEAD"}):
        raise APIError(405, "method_not_allowed")
    if path == "/api/v2/periods":
        return {
            "now": int(now.timestamp() * 1000),
            "periods": {
                key: {"period": value, "start": int(start.timestamp() * 1000)}
                for key, (value, start) in all_periods.items()
            },
        }, "application/json"
    if path == "/api/v2/releases":
        force = "refresh=1" in environ.get("QUERY_STRING", "")
        payload, status = release_proxy.get_releases_payload(force_refresh=force)
        if status != 200 or payload is None:
            raise APIError(502, "releases_unavailable")
        return payload, "application/json"
    period, start = all_periods[scope]
    with closing(connect()) as database:
        if path == "/api/v2/insights":
            return cloud_insights(database, all_periods), "application/json"
        if path == "/healthz":
            database.execute("SELECT 1 FROM all_entries LIMIT 1").fetchone()
            return {"status": "ok"}, "application/json"
        if endpoint in {"/", "/api/v1/board", "/api/v2/board/"}:
            data = board(database, period, scope)
            if path == "/":
                return board_page(data, scope), "text/html"
            return data, "application/json"
        owner = owner_id(environ)
        if method == "PUT":
            value = read_json(environ)
            if endpoint == "/api/v1/entry":
                if not isinstance(value, dict) or set(value) != {"period", "nickname", "minutes"}:
                    raise APIError(400, "invalid_body")
                nickname = checked_nickname(value.pop("nickname"))
                minutes = checked_minutes(value, period, start, now, minimum=1)
                with database:
                    save_result(database, scope, period, owner, nickname, minutes)
                    return member(database, owner, period, scope), "application/json"
            if not isinstance(value, dict) or set(value) != {"nickname", "results"}:
                raise APIError(400, "invalid_body")
            nickname = checked_nickname(value["nickname"])
            results = value["results"]
            if not isinstance(results, dict) or set(results) != set(SCOPES):
                raise APIError(400, "invalid_body")
            minutes = {key: checked_minutes(results[key], p, s, now, minimum=0) for key, (p, s) in all_periods.items()}
            if not any(minutes.values()):
                raise APIError(400, "invalid_minutes")
            with database:
                for key, (key_period, _) in all_periods.items():
                    save_result(database, key, key_period, owner, nickname, minutes[key])
            return {"status": "saved"}, "application/json"
        if method == "DELETE":
            with database:
                database.execute("DELETE FROM entries WHERE owner = ?", (owner,))
                database.execute("DELETE FROM period_entries WHERE owner = ?", (owner,))
            if endpoint == "/api/v2/entry":
                return {"status": "deleted"}, "application/json"
        return member(database, owner, period, scope), "application/json"


def web_response(path, method, if_none_match, accept_encoding=""):
    if method not in {"GET", "HEAD"}:
        raise APIError(405, "method_not_allowed")
    normalized = path.rstrip("/") or "/"
    is_page = normalized in WEB_PAGES
    versioned_asset = False
    if is_page:
        asset, kind = WEB_ROOT / "index.html", "text/html"
    elif path in SEO_FILES:
        asset, kind = SEO_FILES[path]
    else:
        if not ASSET_PATH.fullmatch(path):
            raise APIError(404, "not_found")
        raw_rel = path.removeprefix("/assets/")
        rel = VERSION_PREFIX.sub("", raw_rel, count=1)
        versioned_asset = rel != raw_rel
        asset = WEB_ROOT / rel
        kind = ASSET_TYPES.get(asset.suffix)
        if kind is None:
            raise APIError(404, "not_found")
    try:
        # 在同一个文件描述符上取版本和内容，切换部署目录时也能保持一致。
        with asset.open("rb") as stream:
            info = os.fstat(stream.fileno())
            tag = (
                f'"{info.st_ino:x}-{info.st_mtime_ns:x}-{info.st_ctime_ns:x}-{info.st_size:x}-{ASSET_TAG}"'
                if is_page
                else f'"{info.st_ino:x}-{info.st_mtime_ns:x}-{info.st_ctime_ns:x}-{info.st_size:x}"'
            )
            validators = {item.strip().removeprefix("W/") for item in if_none_match.split(",")}
            unchanged = tag in validators or "*" in validators
            cache_control = (
                "public, max-age=31536000, immutable, no-transform" if versioned_asset else "no-cache, no-transform"
            )
            headers = [("ETag", f"W/{tag}"), ("Cache-Control", cache_control)]
            if unchanged:
                return 304, b"", headers
            compressible = any(kind.startswith(p) for p in _COMPRESSIBLE_PREFIXES) and info.st_size >= 512
            use_gzip = compressible and ("gzip" in accept_encoding.lower())
            cache_key = (str(asset), tag, use_gzip)
            data = None
            with _STATIC_CACHE_LOCK:
                if cache_key in _STATIC_CACHE:
                    _STATIC_CACHE.move_to_end(cache_key)
                    data = _STATIC_CACHE[cache_key]
            if data is None:
                raw_data = stream.read()
                if is_page:
                    raw_data = raw_data.replace(b'"/assets/', f'"/assets/{ASSET_TAG}/'.encode("ascii"))
                elif path == "/sw.js":
                    raw_data = raw_data.replace(b"__PODHOURS_ASSET_HASH__", ASSET_TAG.encode("ascii"))
                data = gzip.compress(raw_data, compresslevel=4) if use_gzip else raw_data
                if len(data) <= 524_288:
                    with _STATIC_CACHE_LOCK:
                        _STATIC_CACHE[cache_key] = data
                        _STATIC_CACHE.move_to_end(cache_key)
                        while len(_STATIC_CACHE) > _STATIC_CACHE_MAX:
                            _STATIC_CACHE.popitem(last=False)
            content_type = kind if kind.startswith("image/") else f"{kind}; charset=utf-8"
            if compressible:
                headers.append(("Vary", "Accept-Encoding"))
            if use_gzip:
                headers.append(("Content-Encoding", "gzip"))
            headers.extend([("Content-Type", content_type), ("Content-Length", str(len(data)))])
            return 200, b"" if method == "HEAD" else data, headers
    except FileNotFoundError:
        raise APIError(404, "not_found") from None


def api_response(data, kind, status=200):
    if kind == "application/json":
        data = json.dumps(data, ensure_ascii=False)
    body = data.encode("utf-8")
    return (
        status,
        body,
        [
            ("Content-Type", f"{kind}; charset=utf-8"),
            ("Content-Length", str(len(body))),
            ("Cache-Control", "no-store"),
        ],
    )


def api_cors_headers(environ):
    path = environ.get("PATH_INFO", "")
    if path != "/healthz" and not path.startswith("/api/"):
        return []
    origin = environ.get("HTTP_ORIGIN", "").strip().rstrip("/")
    if not origin or origin not in ALLOWED_CORS_ORIGINS:
        return [("Vary", "Origin")]
    return [
        ("Access-Control-Allow-Origin", origin),
        ("Vary", "Origin"),
        ("Access-Control-Allow-Methods", "GET, HEAD, PUT, DELETE, OPTIONS"),
        ("Access-Control-Allow-Headers", "Authorization, Content-Type"),
        ("Access-Control-Max-Age", "86400"),
    ]


def application(environ, start_response):
    path = environ["PATH_INFO"]
    method = environ["REQUEST_METHOD"]
    normalized_page = path.rstrip("/") or "/"
    # 静态文件和 API 共用来源，原始健康数据只能在浏览器 Worker 中处理。
    is_web = (
        path.startswith("/assets/")
        or path in SEO_FILES
        or (normalized_page in WEB_PAGES and (WEB_ROOT / "index.html").is_file())
    )
    cors_headers = api_cors_headers(environ)
    if method == "OPTIONS" and not is_web and (path == "/healthz" or path.startswith("/api/")):
        start_response(
            "204 No Content",
            cors_headers
            + [
                ("Content-Length", "0"),
                ("X-Content-Type-Options", "nosniff"),
                ("Referrer-Policy", "no-referrer"),
                ("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'"),
            ],
        )
        return [b""]
    try:
        if is_web:
            status, body, headers = web_response(
                path,
                method,
                environ.get("HTTP_IF_NONE_MATCH", ""),
                environ.get("HTTP_ACCEPT_ENCODING", ""),
            )
        else:
            status, body, headers = api_response(*route(environ))
    except APIError as error:
        status, body, headers = api_response({"error": error.code}, "application/json", error.status)
    except sqlite3.Error:
        status, body, headers = api_response({"error": "database_unavailable"}, "application/json", 503)
    start_response(
        f"{status} {HTTPStatus(status).phrase}",
        headers
        + cors_headers
        + [
            ("X-Content-Type-Options", "nosniff"),
            ("Referrer-Policy", "no-referrer"),
            (
                "Content-Security-Policy",
                WEB_POLICY if is_web else "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'",
            ),
        ],
    )
    return [b"" if method == "HEAD" else body]


if __name__ == "__main__":
    initialize()
