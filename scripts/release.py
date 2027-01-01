#!/usr/bin/env python3
"""Add files to the Fola Maps 0.1.1 release — nothing else.

The release itself (its body and the assets already on it) is set by hand
and must stay as it is. This script therefore never deletes an asset, never
replaces one, and never edits the release body: it only uploads files from
dist whose names are not on the release yet, and lists the ones that already
are as "left alone". A file cannot be added twice with the same name; a
deliberate replacement stays a manual step.

The token comes from git's credential cache (prime it with
`git credential approve`); it is never printed.

Usage:
    python3 scripts/release.py [--dist DIR] [--dry-run]
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO = "xrejenx/FolaMaps"
TAG = "0.1.1"
API = f"https://api.github.com/repos/{REPO}"
UPLOAD = f"https://uploads.github.com/repos/{REPO}"


def token() -> str:
    result = subprocess.run(
        ["git", "credential", "fill"],
        input="protocol=https\nhost=github.com\n\n",
        text=True,
        capture_output=True,
        env={**os.environ, "GIT_TERMINAL_PROMPT": "0"},
    )
    fields = dict(
        line.split("=", 1)
        for line in result.stdout.splitlines()
        if "=" in line
    )
    if not fields.get("password"):
        raise SystemExit(
            "no GitHub token in git's credential cache; prime it with "
            "`git credential approve` first"
        )
    return fields["password"]


def call(
    method: str,
    url: str,
    data: bytes | None = None,
    content_type: str = "application/json",
) -> dict | list | None:
    request = urllib.request.Request(url, data=data, method=method)
    request.add_header("Authorization", f"token {token()}")
    request.add_header("Accept", "application/vnd.github+json")
    request.add_header("User-Agent", "folamaps-release")
    if data is not None:
        request.add_header("Content-Type", content_type)
    try:
        with urllib.request.urlopen(request) as response:
            body = response.read()
    except urllib.error.HTTPError as error:
        raise SystemExit(f"{method} {url}: HTTP {error.code}: {error.read().decode()[:500]}")
    if not body:
        return None
    return json.loads(body)


def release_by_tag(tag: str) -> dict | None:
    try:
        return call("GET", f"{API}/releases/tags/{tag}")
    except SystemExit as error:
        if "HTTP 404" in str(error):
            return None
        raise


def upload(release_id: int, path: Path, dry_run: bool) -> None:
    name = path.name
    if dry_run:
        print(f"  upload {name} ({path.stat().st_size} bytes)")
        return
    url = f"{UPLOAD}/releases/{release_id}/assets?name={urllib.parse.quote(name)}"
    call("POST", url, data=path.read_bytes(), content_type="application/octet-stream")
    print(f"  uploaded {name}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dist", default=str(ROOT / "dist"))
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    dist = Path(args.dist).resolve()
    packages = sorted(dist.glob("FolaMaps-0.1.1-*.hmod"))
    if len(packages) != 13:
        raise SystemExit(f"expected 13 packages in {dist}, found {len(packages)}")
    zips = sorted(dist.glob("fola-maps-*-source-*.zip"))
    if len(zips) != 12:
        raise SystemExit(f"expected 12 source zips in {dist}, found {len(zips)}")
    for package in packages:
        if package.stat().st_size == 0:
            raise SystemExit(f"{package} is empty")

    release = release_by_tag(TAG)
    if release is None:
        raise SystemExit(
            f"the {TAG} release was not found; it is created by hand, "
            "this script only adds files to it"
        )
    print(f"release {TAG}: adding new files only")
    existing = {asset["name"]: asset for asset in release.get("assets", [])}
    for path in [*packages, *zips]:
        if path.name in existing:
            print(f"  {path.name}: already on the release, left alone")
            continue
        upload(release["id"], path, args.dry_run)
    print("done; nothing was deleted or replaced")


if __name__ == "__main__":
    main()
