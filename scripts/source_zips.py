#!/usr/bin/env python3
"""Build a source zip for every Fola Maps package.

Each `.hmod` pins one Horizon game commit. While Horizon's signed releases
list pins that commit, the launcher builds the package directly. When the list
rotates the commit out (as it did for the 26.3 builds), the package can still
be built by the developer route: the launcher reads a `developer-*` version
folder's own source snapshot ("a developer install's commit is in no releases
list: its own snapshot is the source"). Each zip here is exactly that folder,
in the form INSTALL-SOURCE-ZIPS.md describes:

    developer-<name>/.installed
    developer-<name>/developer.json      {"revision": "<the full commit>"}
    developer-<name>/developer-source.tar the official repository's content
                                         at that commit, in the flat layout
                                         `git archive` writes
    developer-<name>/research-lock.json  the repository's own file there

Usage:
    python3 scripts/source_zips.py [--out DIR] [--repo PATH] [--only LABEL ...]

`--repo` is a checkout (a plain or partial clone) of
https://github.com/horizon-rust/horizon; commits it lacks are fetched from it
on demand. Without `--repo`, one is cloned into the cache folder.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_packages as packages

ROOT = Path(__file__).resolve().parent.parent
UPSTREAM = "https://github.com/horizon-rust/horizon"


def folder_name(label: str) -> str:
    """`nightly-12-27-32847fd` -> `developer-fola1227-32847fd`; `nightly-11-22`
    -> `developer-fola1122`, the name the 26.3 zips already ship."""
    date = label.removeprefix("nightly-")
    return "developer-fola" + date.replace("-", "", 1)


def zip_name(label: str, game: str) -> str:
    date = label.removeprefix("nightly-")
    return f"fola-maps-{game}-source-{date}.zip"


def run(command: list[str], **kwargs) -> str:
    result = subprocess.run(command, capture_output=True, text=True, **kwargs)
    if result.returncode != 0:
        raise SystemExit(f"{' '.join(command[:3])}… failed with {result.returncode}:\n{result.stderr[-2000:]}")
    return result.stdout


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def ensure_commit(repo: Path, commit: str) -> None:
    if subprocess.run(
        ["git", "-C", str(repo), "cat-file", "-e", f"{commit}^{{commit}}"],
        capture_output=True,
    ).returncode != 0:
        print(f"fetching {commit[:7]} into {repo}")
        run(["git", "-C", str(repo), "fetch", "--quiet", "--depth", "1", "origin", commit])


def build_zip(label: str, commit: str, game: str, repo: Path, out: Path) -> dict:
    folder = folder_name(label)
    ensure_commit(repo, commit)
    with tempfile.TemporaryDirectory(prefix="folamaps-source-") as temp:
        root = Path(temp) / folder
        root.mkdir()
        # The official repository's content at that commit, flat: the same
        # form the 26.3 zips ship and the launcher's own developer install
        # writes. `git archive` of a partial clone fetches the blobs it needs.
        with (root / "developer-source.tar").open("wb") as tar:
            archive = subprocess.run(
                ["git", "-C", str(repo), "archive", "--format=tar", commit],
                stdout=tar,
                stderr=subprocess.PIPE,
            )
        if archive.returncode != 0:
            raise SystemExit(f"git archive {commit[:7]} failed: {archive.stderr.decode()[-2000:]}")
        (root / "developer.json").write_text(json.dumps({"revision": commit}) + "\n")
        (root / "research-lock.json").write_bytes(
            subprocess.run(
                ["git", "-C", str(repo), "show", f"{commit}:research-lock.json"],
                capture_output=True,
                check=True,
            ).stdout
        )
        (root / ".installed").write_text("")
        target = out / zip_name(label, game)
        with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as zip_file:
            for file in sorted(root.iterdir(), key=lambda path: path.name):
                zip_file.write(file, f"{folder}/{file.name}")
        return {
            "label": label,
            "build": commit,
            "game": game,
            "folder": folder,
            "file": target.name,
            "size": target.stat().st_size,
            "sha256": sha256(target),
        }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=str(ROOT / "dist"))
    parser.add_argument("--repo")
    parser.add_argument("--only", nargs="*", help="build these labels' zips only")
    args = parser.parse_args()
    out = Path(args.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    repo = Path(args.repo).resolve() if args.repo else out / "horizon"
    if not repo.exists():
        print(f"cloning {UPSTREAM} into {repo}")
        run(["git", "clone", "--quiet", "--filter=blob:none", "--no-checkout", UPSTREAM, str(repo)])
    # Every package, one zip per Horizon build. The Stable package is the
    # 12-24 build byte for byte, so it shares the 12-24 zip.
    builds = [(label, commit, "26.4.1") for label, commit, *_ in packages.BUILDS_264]
    builds += [(label, commit, "26.3") for label, commit, *_ in packages.BUILDS_263]
    records = []
    for label, commit, game in builds:
        if args.only and label not in args.only:
            continue
        print(f"== {label} ==")
        records.append(build_zip(label, commit, game, repo, out))
    (out / "source-zips.json").write_text(json.dumps(records, indent=2) + "\n")
    print()
    for record in records:
        print(f"{record['file']}  {record['folder']}  {record['size']:,} bytes")


if __name__ == "__main__":
    main()
