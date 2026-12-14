"""从 GitHub Releases 拉取更新日志并提供服务端内存缓存与陈旧容灾。"""

from __future__ import annotations

import json
import os
import threading
import time
import urllib.error
import urllib.request
from datetime import UTC, datetime

DEFAULT_GITHUB_REPO = "Matrtex/PodHours-PodsStats"
CACHE_TTL_SECONDS = 600
REQUEST_TIMEOUT_SECONDS = 8
MAX_RELEASES = 20

_CACHE_LOCK = threading.Lock()
_CACHE_STATE: dict[str, object] = {
    "repo": "",
    "etag": "",
    "fetched_at": 0.0,
    "fetched_iso": "",
    "releases": None,
}


def github_repo() -> str:
    return os.environ.get("PODHOURS_GITHUB_REPO", DEFAULT_GITHUB_REPO).strip() or DEFAULT_GITHUB_REPO


def github_releases_url(repo: str | None = None) -> str:
    slug = (repo or github_repo()).strip("/")
    return f"https://api.github.com/repos/{slug}/releases?per_page={MAX_RELEASES}"


def _github_token() -> str:
    return (os.environ.get("PODHOURS_GITHUB_TOKEN") or os.environ.get("GITHUB_TOKEN") or "").strip()


def _normalize_assets(raw_assets: object) -> list[dict[str, object]]:
    if not isinstance(raw_assets, list):
        return []
    assets: list[dict[str, object]] = []
    for asset in raw_assets:
        if not isinstance(asset, dict):
            continue
        name = str(asset.get("name") or "").strip()
        download_url = str(asset.get("browser_download_url") or "").strip()
        if not name or not download_url.startswith("https://github.com/"):
            continue
        try:
            size = int(asset.get("size") or 0)
        except (TypeError, ValueError):
            size = 0
        assets.append(
            {
                "name": name,
                "browser_download_url": download_url,
                "size": max(0, size),
            }
        )
    return assets


def _normalize_releases(raw_items: object, repo: str) -> list[dict[str, object]]:
    if not isinstance(raw_items, list):
        return []
    result: list[dict[str, object]] = []
    for item in raw_items:
        if not isinstance(item, dict):
            continue
        if item.get("draft") or item.get("prerelease"):
            continue
        tag = str(item.get("tag_name") or "").strip()
        if not tag:
            continue
        name = str(item.get("name") or "").strip() or tag
        body = str(item.get("body") or "")
        published_at = str(item.get("published_at") or "").strip()
        html_url = str(item.get("html_url") or "").strip() or f"https://github.com/{repo}/releases/tag/{tag}"
        result.append(
            {
                "tag_name": tag,
                "name": name,
                "body": body,
                "published_at": published_at,
                "html_url": html_url,
                "assets": _normalize_assets(item.get("assets")),
                "draft": False,
                "prerelease": False,
            }
        )
    result.sort(key=lambda entry: str(entry.get("published_at") or ""), reverse=True)
    return result


def _fetch_from_github(repo: str, etag: str) -> tuple[str, list[dict[str, object]] | None, str]:
    """向 GitHub Releases API 发起条件请求，返回 (status, releases, new_etag)。"""
    headers = {
        "Accept": "application/vnd.github+json",
        "User-Agent": "PodHours-Server/3.2.0",
        "X-GitHub-Api-Version": "2022-11-28",
    }
    token = _github_token()
    if token:
        headers["Authorization"] = f"Bearer {token}"
    if etag:
        headers["If-None-Match"] = etag

    request = urllib.request.Request(github_releases_url(repo), headers=headers, method="GET")
    try:
        with urllib.request.urlopen(request, timeout=REQUEST_TIMEOUT_SECONDS) as response:
            payload = json.loads(response.read().decode("utf-8"))
            new_etag = response.headers.get("ETag", "").strip()
            return "ok", _normalize_releases(payload, repo), new_etag
    except urllib.error.HTTPError as error:
        if error.code == 304:
            return "not_modified", None, etag
        raise


def get_releases_payload(force_refresh: bool = False) -> tuple[dict[str, object] | None, int]:
    """返回标准化的更新日志 JSON 载荷与 HTTP 状态码（命中内存缓存或容灾回退）。"""
    repo = github_repo()
    now_mono = time.monotonic()

    with _CACHE_LOCK:
        same_repo = _CACHE_STATE["repo"] == repo
        cached = _CACHE_STATE["releases"] if same_repo else None
        cached_etag = str(_CACHE_STATE["etag"]) if same_repo else ""
        cached_at = float(_CACHE_STATE["fetched_at"]) if same_repo else 0.0
        cached_iso = str(_CACHE_STATE["fetched_iso"]) if same_repo else ""
        if not force_refresh and cached is not None and (now_mono - cached_at) < CACHE_TTL_SECONDS:
            return {
                "source": "server",
                "repo": repo,
                "fetchedAt": cached_iso,
                "stale": False,
                "releases": cached,
            }, 200

    try:
        status, fresh_items, new_etag = _fetch_from_github(repo, cached_etag)
        fetched_iso = datetime.now(UTC).strftime("%Y-%m-%dT%H:%M:%SZ")
        with _CACHE_LOCK:
            if status == "not_modified" and _CACHE_STATE["repo"] == repo and _CACHE_STATE["releases"] is not None:
                _CACHE_STATE["fetched_at"] = time.monotonic()
                _CACHE_STATE["fetched_iso"] = fetched_iso
                releases = _CACHE_STATE["releases"]
            else:
                releases = fresh_items if fresh_items is not None else []
                _CACHE_STATE.update(
                    {
                        "repo": repo,
                        "etag": new_etag,
                        "fetched_at": time.monotonic(),
                        "fetched_iso": fetched_iso,
                        "releases": releases,
                    }
                )
        return {
            "source": "server",
            "repo": repo,
            "fetchedAt": fetched_iso,
            "stale": False,
            "releases": releases,
        }, 200
    except Exception:
        # GitHub 临时超时或限流时，若仍有历史内存缓存则返回陈旧缓存保证可用性。
        with _CACHE_LOCK:
            if _CACHE_STATE["repo"] == repo and _CACHE_STATE["releases"] is not None:
                return {
                    "source": "server",
                    "repo": repo,
                    "fetchedAt": str(_CACHE_STATE["fetched_iso"]),
                    "stale": True,
                    "releases": _CACHE_STATE["releases"],
                }, 200
        return None, 502


def clear_cache() -> None:
    with _CACHE_LOCK:
        _CACHE_STATE.update({"repo": "", "etag": "", "fetched_at": 0.0, "fetched_iso": "", "releases": None})
