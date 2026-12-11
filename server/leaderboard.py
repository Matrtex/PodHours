import hashlib
import html
import json
import os
import re
import sqlite3
import unicodedata
from contextlib import closing
from datetime import UTC, datetime
from http import HTTPStatus
from pathlib import Path


DATABASE = Path(os.environ.get("PODHOURS_DB", "leaderboard.sqlite3"))
TOKEN = re.compile(r"[A-Za-z0-9-]{64,88}", re.ASCII)
MAX_BODY = 1024


class APIError(Exception):
    def __init__(self, status, code):
        self.status = status
        self.code = code


def connect():
    database = sqlite3.connect(DATABASE, timeout=5)
    database.row_factory = sqlite3.Row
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
        database.execute(
            "CREATE INDEX IF NOT EXISTS board_order ON entries(period, minutes DESC, owner)"
        )


def owner_id(environ):
    kind, _, token = environ.get("HTTP_AUTHORIZATION", "").partition(" ")
    if kind.lower() != "bearer" or not TOKEN.fullmatch(token):
        raise APIError(401, "authorization_required")
    return hashlib.sha256(token.encode("ascii")).hexdigest()


def submission(environ, period, now):
    if environ.get("CONTENT_TYPE", "").partition(";")[0].strip().lower() != "application/json":
        raise APIError(415, "json_required")
    try:
        size = int(environ.get("CONTENT_LENGTH") or "0")
    except ValueError:
        raise APIError(400, "invalid_body") from None
    if not 0 < size <= MAX_BODY:
        raise APIError(413 if size > MAX_BODY else 400, "invalid_body_length")
    try:
        value = json.loads(environ["wsgi.input"].read(size))
    except (ValueError, UnicodeError, RecursionError):
        raise APIError(400, "invalid_body") from None
    if not isinstance(value, dict) or set(value) != {"period", "nickname", "minutes"}:
        raise APIError(400, "invalid_body")
    if value["period"] != period:
        raise APIError(409, "period_changed")
    nickname = value["nickname"]
    if not isinstance(nickname, str):
        raise APIError(400, "invalid_nickname")
    nickname = unicodedata.normalize("NFC", nickname).strip()
    if not 1 <= len(nickname) <= 24 or any(unicodedata.category(char) in {"Cc", "Cf", "Cs"} for char in nickname):
        raise APIError(400, "invalid_nickname")
    elapsed = int((now - now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)).total_seconds() // 60)
    minutes = value["minutes"]
    if type(minutes) is not int or not 1 <= minutes <= elapsed:
        raise APIError(400, "invalid_minutes")
    return nickname, minutes


def board(database, period):
    rows = database.execute(
        """SELECT RANK() OVER (ORDER BY minutes DESC) AS rank, nickname, minutes
           FROM entries WHERE period = ? ORDER BY minutes DESC, owner LIMIT 100""",
        (period,),
    )
    return {"period": period, "entries": [dict(row) for row in rows]}


def member(database, owner, period):
    row = database.execute(
        """SELECT nickname, minutes,
           (SELECT COUNT(*) + 1 FROM entries AS others
            WHERE others.period = current.period AND others.minutes > current.minutes) AS rank
           FROM entries AS current WHERE owner = ? AND period = ?""",
        (owner, period),
    ).fetchone()
    return {"period": period, "entry": dict(row) if row else None}


def board_page(data):
    rows = "".join(
        f'<tr><td>{row["rank"]}</td><td>{html.escape(row["nickname"])}</td>'
        f'<td>{row["minutes"] // 60} h {row["minutes"] % 60} min</td></tr>'
        for row in data["entries"]
    )
    if not rows:
        rows = '<tr><td colspan="3" class="empty">本月暂无参榜记录</td></tr>'
    return f"""<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>PodHours 聆听排行榜</title>
<style>
body{{font:16px system-ui,sans-serif;line-height:1.5;margin:0;color:#17212e;background:#f6f7f9}}
main{{max-width:740px;margin:auto;padding:40px 20px}}
h1{{font-size:1.9rem;margin:0 0 5px}}
p{{margin:0 0 22px;color:#4a586b}}
table{{width:100%;table-layout:fixed;border-collapse:collapse;background:#fff}}
th,td{{padding:12px 10px;text-align:left;border-bottom:1px solid #e1e6ed;overflow-wrap:anywhere}}
th{{font-size:.88rem;color:#3d5068;background:#eaf0f8}}
th:first-child{{width:15%}}th:last-child{{width:29%}}td:last-child{{font-variant-numeric:tabular-nums}}
.empty{{color:#4a586b;text-align:center;padding:26px 10px}}
</style></head><body><main><h1>PodHours 聆听排行榜</h1>
<p>{data["period"]} · UTC 月榜 · 由参与者自报</p>
<table><thead><tr><th scope="col">排名</th><th scope="col">昵称</th><th scope="col">聆听时长</th></tr></thead>
<tbody>{rows}</tbody></table></main></body></html>"""


def route(environ):
    method = environ["REQUEST_METHOD"]
    path = environ["PATH_INFO"]
    now = datetime.now(UTC)
    period = now.strftime("%Y-%m")
    if path not in {"/", "/healthz", "/api/v1/board", "/api/v1/entry"}:
        raise APIError(404, "not_found")
    if method not in ({"GET", "PUT", "DELETE"} if path == "/api/v1/entry" else {"GET", "HEAD"}):
        raise APIError(405, "method_not_allowed")
    with closing(connect()) as database:
        if path == "/healthz":
            database.execute("SELECT 1 FROM entries LIMIT 1").fetchone()
            return {"status": "ok"}, "application/json"
        if path in {"/", "/api/v1/board"}:
            data = board(database, period)
            if path == "/":
                return board_page(data), "text/html"
            return data, "application/json"
        owner = owner_id(environ)
        if method == "PUT":
            nickname, minutes = submission(environ, period, now)
            with database:
                database.execute("DELETE FROM entries WHERE period < ?", (period,))
                database.execute(
                    """INSERT INTO entries(owner, period, nickname, minutes) VALUES (?, ?, ?, ?)
                       ON CONFLICT(owner) DO UPDATE SET
                       period=excluded.period, nickname=excluded.nickname, minutes=excluded.minutes""",
                    (owner, period, nickname, minutes),
                )
                return member(database, owner, period), "application/json"
        if method == "DELETE":
            with database:
                database.execute("DELETE FROM entries WHERE owner = ?", (owner,))
        return member(database, owner, period), "application/json"


def application(environ, start_response):
    status = 200
    try:
        data, kind = route(environ)
    except APIError as error:
        status = error.status
        data, kind = {"error": error.code}, "application/json"
    except sqlite3.Error:
        status = 503
        data, kind = {"error": "database_unavailable"}, "application/json"
    body = (json.dumps(data, ensure_ascii=False) if kind == "application/json" else data).encode("utf-8")
    start_response(f"{status} {HTTPStatus(status).phrase}", [
        ("Content-Type", f"{kind}; charset=utf-8"),
        ("Content-Length", str(len(body))),
        ("Cache-Control", "no-store"),
        ("X-Content-Type-Options", "nosniff"),
        ("Referrer-Policy", "no-referrer"),
        ("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'"),
    ])
    return [b"" if environ["REQUEST_METHOD"] == "HEAD" else body]


if __name__ == "__main__":
    initialize()
