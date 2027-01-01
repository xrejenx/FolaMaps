#!/usr/bin/env python3
"""Build Fola Maps packages with Horizon's own launcher, the way players do.

`cargo horizon-mod check` compiles the mod crate against the signed SDK, but
it cannot compile the code a mod injects into the game (`[[native.module]]`
and `[[native.mixin]]` rows): that happens only in the launcher's
`native-build`, which applies the mixins and compiles the patched game. This
script runs that build for each package in `dist/builds.json` (made by
`build_packages.py`) and reports which packages install.

The launcher does the rest: it brings its own Rust, the mod tools and the
prebuilt game of each build (about 2 GB the first time, kept in `--home`).

Usage:
    python3 scripts/verify_native_build.py [--dist DIR] [--home DIR]
        [--launcher PATH] [--only LABEL ...]

`--launcher` is a Horizon launcher program (`horizon-launcher`); without it
the newest one is downloaded from Horizon's releases. Linux also needs the
system libraries the launcher names if they are missing (ALSA's and libudev's
development files, as for building the game).
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RELEASES = "https://api.github.com/repos/horizon-rust/horizon/releases?per_page=100"
DOWNLOADS = "https://github.com/horizon-rust/horizon/releases/download"
LOCK = "https://raw.githubusercontent.com/horizon-rust/horizon/{sha}/research-lock.json"
ASSET = {
    ("linux", "x86_64"): "horizon-launcher-linux-x86_64.tar.gz",
    ("windows", "x86_64"): "horizon-launcher-windows-x64.zip",
    ("macos", "aarch64"): "horizon-launcher-macos-arm64.zip",
    ("macos", "x86_64"): "horizon-launcher-macos-x64.zip",
}
PROGRAM = "horizon-launcher.exe" if sys.platform == "win32" else "horizon-launcher"


def download(url: str, target: Path) -> None:
    request = urllib.request.Request(url, headers={"User-Agent": "folamaps-verify"})
    with urllib.request.urlopen(request) as response, target.open("wb") as handle:
        shutil.copyfileobj(response, handle)


def newest_launcher(home: Path) -> Path:
    """The newest launcher release, downloaded once into `home/launcher`."""
    root = home / "launcher"
    program = root / PROGRAM
    if program.is_file():
        return program
    request = urllib.request.Request(RELEASES, headers={"User-Agent": "folamaps-verify"})
    with urllib.request.urlopen(request) as response:
        releases = json.load(response)
    asset = ASSET.get((sys.platform if sys.platform != "win32" else "windows", os.environ.get("PROCESSOR_ARCHITECTURE", "x86_64").lower()))
    if asset is None:
        raise SystemExit(f"Horizon publishes no launcher for {sys.platform}")
    tag = next((r["tag_name"] for r in releases if r["tag_name"].startswith("launcher@") and any(a["name"] == asset for a in r["assets"])), None)
    if tag is None:
        raise SystemExit("no Horizon launcher release was found")
    root.mkdir(parents=True, exist_ok=True)
    archive = root / asset
    print(f"downloading Horizon launcher {tag}")
    download(f"{DOWNLOADS}/{tag.replace('@', '%40')}/{asset}", archive)
    if asset.endswith(".zip"):
        with zipfile.ZipFile(archive) as zip_file:
            zip_file.extractall(root)
    else:
        with tarfile.open(archive) as tar:
            tar.extractall(root, filter="data")
    archive.unlink()
    program.chmod(0o755)
    return program


def installed_version(home: Path, tag: str, sha: str) -> None:
    """The engine as an installed version: the build reads its research lock
    and checks that its game files are prepared; the tables themselves are
    not used (FolaMC hands the launcher the same shape)."""
    base = home / "versions" / tag
    if (base / ".installed").is_file():
        return
    base.mkdir(parents=True, exist_ok=True)
    lock = base / "research-lock.json"
    download(LOCK.format(sha=sha), lock)
    minecraft = json.loads(lock.read_text())["minecraft"]["version"]
    prepared = base / ".local" / "horizon-client" / minecraft
    prepared.mkdir(parents=True, exist_ok=True)
    for name in ("horizon-resources.json", "registries.json"):
        (prepared / name).write_text("{}")
    (base / ".installed").write_text("")


def unpack(package: Path, target: Path) -> None:
    with zipfile.ZipFile(package) as zip_file:
        manifest = zip_file.read("horizon-mod.toml").decode()
    # The mod id is the top-level `id` line, before the first table.
    mod_id = re.search(r'^id = "([^"]+)"', manifest.split("\n[", 1)[0], re.M).group(1)
    target = target / mod_id
    shutil.rmtree(target, ignore_errors=True)
    target.mkdir(parents=True)
    with zipfile.ZipFile(package) as zip_file:
        zip_file.extractall(target)


def build(program: Path, home: Path, label: str, tag: str, package: Path) -> tuple[bool, str]:
    work = home / "work" / label
    shutil.rmtree(work, ignore_errors=True)
    unpack(package, work / "mods")
    instance = work / "instance"
    instance.mkdir(parents=True)
    env = {k: v for k, v in os.environ.items() if not k.upper().startswith("HORIZON_")}
    env.update(
        HORIZON_HOME=str(instance),
        HORIZON_LAUNCHER_HOME=str(home),
        XDG_DATA_HOME=str(work / "xdg-data"),
        XDG_CONFIG_HOME=str(work / "xdg-config"),
        HORIZON_LAUNCHER_NO_SELF_UPDATE="1",
        HORIZON_NO_AUDIO="1",
    )
    command = [str(program), "native-build", str(work / "mods"), "--version", tag, "--trust-native-code", "--verbose"]
    result = subprocess.run(command, env=env, capture_output=True, text=True)
    output = result.stdout + result.stderr
    logs = home / "logs"
    logs.mkdir(parents=True, exist_ok=True)
    (logs / f"{label}.log").write_text(output)
    build_log = home / "native" / "build.log"
    if build_log.is_file():
        shutil.copyfile(build_log, logs / f"{label}-build.log")
    # The finished build is a few hundred MB of libraries; the next package
    # makes its own.
    for finished in (home / "versions").glob("native-*"):
        shutil.rmtree(finished, ignore_errors=True)
    ok = "built and selected" in output
    return ok, str(logs / f"{label}.log")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dist", default=str(ROOT / "dist"))
    parser.add_argument("--home", default=str(Path.home() / ".cache" / "folamaps" / "native-verify"))
    parser.add_argument("--launcher")
    parser.add_argument("--only", nargs="*", help="verify these package labels only")
    args = parser.parse_args()
    dist = Path(args.dist).resolve()
    home = Path(args.home).resolve()
    home.mkdir(parents=True, exist_ok=True)
    records = json.loads((dist / "builds.json").read_text())
    program = Path(args.launcher) if args.launcher else newest_launcher(home)
    failed = []
    for record in records:
        label, tag = record["label"], record.get("tag")
        if args.only and label not in args.only:
            continue
        if not tag:
            print(f"{label}: skipped (no engine tag; it builds by the developer route)")
            continue
        print(f"== {label} ({tag}) ==")
        installed_version(home, tag, record["build"])
        ok, log = build(program, home, label, tag, dist / record["file"])
        print(f"{'built' if ok else 'FAILED'}: {log}")
        if not ok:
            failed.append(label)
    if failed:
        raise SystemExit(f"not built: {', '.join(failed)}")
    print("every package built")


if __name__ == "__main__":
    main()
