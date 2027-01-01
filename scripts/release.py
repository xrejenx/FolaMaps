#!/usr/bin/env python3
"""Publish Fola Maps 0.1.1 and refresh the 0.1.0 hmod assets.

Creates (or updates) the 0.1.1 release from scripts/release_notes.md,
uploads the thirteen packages built by scripts/build_packages.py (each one
first built with Horizon's launcher by scripts/verify_native_build.py) and
the source zips built by scripts/source_zips.py (one per Horizon build, the
developer route a player uses when Horizon's releases list no longer pins
the build), then replaces the five .hmod assets on the 0.1.0 release with
the matching 0.1.1 packages. The 0.1.0 source zips are left alone.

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
NAME = "Fola Maps 0.1.1"
API = f"https://api.github.com/repos/{REPO}"
UPLOAD = f"https://uploads.github.com/repos/{REPO}"
NOTES = ROOT / "scripts" / "release_notes.md"

REFRESH_010 = [
    "FolaMaps-0.1.1-nightly-11-22-26.hmod",
    "FolaMaps-0.1.1-nightly-12-13-26.hmod",
    "FolaMaps-0.1.1-nightly-12-24-26.hmod",
    "FolaMaps-0.1.1-nightly-12-25-26.hmod",
    "FolaMaps-0.1.1-stable-Week-Of-Dec-21.hmod",
]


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


def delete_asset(asset: dict, dry_run: bool) -> None:
    if dry_run:
        print(f"  delete {asset['name']}")
        return
    call("DELETE", f"{API}/releases/assets/{asset['id']}")
    print(f"  deleted {asset['name']}")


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
    body = NOTES.read_text(encoding="utf-8")
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()

    print(f"release {TAG} ({NAME}) at {commit[:7]}")
    release = release_by_tag(TAG)
    if release is None:
        if args.dry_run:
            print("  would create the release")
        else:
            release = call(
                "POST",
                f"{API}/releases",
                data=json.dumps(
                    {
                        "tag_name": TAG,
                        "target_commitish": commit,
                        "name": NAME,
                        "body": body,
                        "draft": False,
                        "prerelease": False,
                    }
                ).encode(),
            )
            print(f"  created {release['html_url']}")
    else:
        if args.dry_run:
            print("  would update the release body")
        else:
            release = call(
                "PATCH",
                f"{API}/releases/{release['id']}",
                data=json.dumps({"name": NAME, "body": body}).encode(),
            )
            print(f"  updated {release['html_url']}")

    if release is None:
        if not args.dry_run:
            raise SystemExit("the release was not created")
        release = {"id": 0, "assets": []}
    release_id = release["id"]
    existing = {asset["name"]: asset for asset in release.get("assets", [])}
    for package in [*packages, *zips]:
        if package.name in existing:
            delete_asset(existing[package.name], args.dry_run)
        upload(release_id, package, args.dry_run)

    old = release_by_tag("0.1.0")
    if old is None:
        raise SystemExit("the 0.1.0 release was not found")
    print("refresh the 0.1.0 hmod assets")
    for asset in old.get("assets", []):
        if asset["name"].endswith(".hmod"):
            delete_asset(asset, args.dry_run)
    for name in REFRESH_010:
        path = dist / name
        if not path.is_file():
            raise SystemExit(f"missing {path}")
        upload(old["id"], path, args.dry_run)
    note = (
        "> The `.hmod` assets on this release were refreshed to the 0.1.1 "
        "builds for the same Horizon builds. The notes below describe the "
        "original 0.1.0 release.\n\n"
    )
    if note not in old.get("body", ""):
        if args.dry_run:
            print("  would prepend the 0.1.1 asset note to the 0.1.0 body")
        else:
            call(
                "PATCH",
                f"{API}/releases/{old['id']}",
                data=json.dumps({"body": note + old.get("body", "")}).encode(),
            )
            print("  prepended the 0.1.1 asset note to the 0.1.0 body")


if __name__ == "__main__":
    main()
