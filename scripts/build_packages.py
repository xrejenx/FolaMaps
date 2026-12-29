#!/usr/bin/env python3
"""Build every Fola Maps 0.1.1 native package.

The 26.4.1 packages are built from native/ against each Horizon build's
signed SDK. The two 26.3 packages keep their 0.1.0 source (that source
predates the 26.4.1 game changes) and are refreshed to 0.1.1 with the new
logo and README.

Usage:
    python3 scripts/build_packages.py [--out DIR]

Requires cargo-horizon-mod on PATH (cargo install --locked --git
https://github.com/horizon-rust/horizon cargo-horizon-mod) and network
access to Horizon's signed SDK releases.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NATIVE = ROOT / "native"
MIXINS_264 = "4b21053b491513f3991272cca1898e39889de06c"

# label, horizon commit, package suffix
BUILDS_264 = [
    ("nightly-12-28-a397cae", "a397caeaceaf33013856fcc42e439022effa5edb"),
    ("nightly-12-28-0ee5716", "0ee5716f88bfaa425dfff7755b64244b5e99f17d"),
    ("nightly-12-27-32847fd", "32847fd831fbc510add5a2596e3350a8df2d0790"),
    ("nightly-12-27-050b304", "050b30414bdb49c022cc73e0bcdee6af25f6ea6a"),
    ("nightly-12-25", "0342a42bd8279d6d5ba4b06ef6f3271b797f5667"),
    ("nightly-12-24", "ee172b7b26ebc080a62d0914363e5e3c4de68c84"),
]

# The Stable channel serves the newest Nightly of the week of Dec 21,
# which is the 12-24 build ee172b7. It is the same package under the
# Stable name.
STABLE = ("stable-Week-Of-Dec-21", "nightly-12-24")

# label, horizon commit, mixins, 0.1.0 asset name
BUILDS_263 = [
    (
        "nightly-12-13",
        "7ec3f5b46c2cd06bff377e8080bffef3e7edff19",
        "e59da9094f0c2fdda6c627fe9eff22dec6a906f0",
        "FolaMaps-0.1.0-nightly-12-13-26.hmod",
    ),
    (
        "nightly-11-22",
        "f1bb66f353cf67f2aa4665293fc75c8d91186fc7",
        "e59da9094f0c2fdda6c627fe9eff22dec6a906f0",
        "FolaMaps-0.1.0-nightly-11-22-26.hmod",
    ),
]
RELEASE_010 = "https://github.com/xrejenx/FolaMaps/releases/download/0.1.0"


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def run(command: list[str], cwd: Path, allow_mixin_error: bool = False) -> str:
    result = subprocess.run(
        command,
        cwd=cwd,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        env={**os.environ, "CARGO_BUILD_JOBS": "2"},
    )
    output = result.stdout or ""
    if result.returncode != 0:
        if allow_mixin_error and "not yet supported by direct `cargo horizon-mod build`" in output:
            return output
        print(output[-4000:])
        raise SystemExit(f"{command[0]} {command[1]} failed with exit {result.returncode}")
    return output


def package_check(path: Path) -> str:
    return run(["cargo", "horizon-mod", "check", str(path)], ROOT)


def copy_native(destination: Path) -> None:
    shutil.copytree(
        NATIVE,
        destination,
        ignore=shutil.ignore_patterns(".horizon", "target", "*.hmod"),
    )


def build_264(label: str, commit: str, out: Path) -> dict:
    with tempfile.TemporaryDirectory(prefix="folamaps-build-") as temp:
        project = Path(temp) / "native"
        copy_native(project)
        manifest = project / "horizon-mod.toml"
        text = manifest.read_text()
        text, count = re.subn(r'^horizon = "[0-9a-f]+"$', f'horizon = "{commit}"', text, flags=re.M)
        if count != 1:
            raise SystemExit(f"could not repin {manifest}")
        manifest.write_text(text)
        run(["cargo", "horizon-mod", "check"], project)
        run(["cargo", "horizon-mod", "build"], project, allow_mixin_error=True)
        built = project / "target" / "horizon-mod" / "folamaps.hmod"
        if not built.is_file():
            raise SystemExit(f"{label}: build did not produce {built}")
        package_check(built)
        target = out / f"FolaMaps-0.1.1-{label}-26.hmod"
        shutil.copy2(built, target)
        return {
            "label": label,
            "build": commit,
            "game": "26.4.1",
            "file": target.name,
            "size": target.stat().st_size,
            "sha256": sha256(target),
            "source": "native/",
        }


def static_icon() -> bytes:
    from PIL import Image

    animated = Image.open(NATIVE / "icon.png")
    animated.seek(0)
    import io

    buffer = io.BytesIO()
    animated.convert("RGB").save(buffer, format="PNG", optimize=True)
    return buffer.getvalue()


def repackage_263(label: str, commit: str, mixins: str, asset: str, out: Path) -> dict:
    url = f"{RELEASE_010}/{asset}"
    with urllib.request.urlopen(url) as response:
        source = response.read()
    with tempfile.TemporaryDirectory(prefix="folamaps-263-") as temp:
        archive = Path(temp) / asset
        archive.write_bytes(source)
        with zipfile.ZipFile(archive) as zip_file:
            names = zip_file.namelist()
            files = {name: zip_file.read(name) for name in names}
        manifest = files["horizon-mod.toml"].decode()
        if f'horizon = "{commit}"' not in manifest:
            raise SystemExit(f"{label}: 0.1.0 package is pinned to another build")
        if f'mixins = "{mixins}"' not in manifest:
            raise SystemExit(f"{label}: 0.1.0 package uses another mixins revision")
        manifest = manifest.replace('version = "0.1.0"', 'version = "0.1.1"', 1)
        files["horizon-mod.toml"] = manifest.encode()
        cargo = files["Cargo.toml"].decode().replace(
            'version = "0.1.0"', 'version = "0.1.1"', 1
        )
        files["Cargo.toml"] = cargo.encode()
        lock = files["Cargo.lock"].decode()
        lock = lock.replace(
            'name = "FolaMaps"\nversion = "0.1.0"',
            'name = "FolaMaps"\nversion = "0.1.1"',
            1,
        )
        files["Cargo.lock"] = lock.encode()
        files["icon.png"] = static_icon()
        files["README.md"] = (NATIVE / "README.md").read_bytes()
        target = out / f"FolaMaps-0.1.1-{label}-26.hmod"
        with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as zip_file:
            for name in names:
                zip_file.writestr(name, files[name])
        package_check(target)
        return {
            "label": label,
            "build": commit,
            "game": "26.3",
            "file": target.name,
            "size": target.stat().st_size,
            "sha256": sha256(target),
            "source": "0.1.0 package refreshed to 0.1.1",
        }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=str(ROOT / "dist"))
    args = parser.parse_args()
    out = Path(args.out).resolve()
    out.mkdir(parents=True, exist_ok=True)

    records = []
    for label, commit in BUILDS_264:
        print(f"== {label} ==")
        records.append(build_264(label, commit, out))

    stable_label, stable_from = STABLE
    stable_source = out / f"FolaMaps-0.1.1-{stable_from}-26.hmod"
    stable_target = out / f"FolaMaps-0.1.1-{stable_label}.hmod"
    shutil.copy2(stable_source, stable_target)
    stable = dict(next(r for r in records if r["label"] == stable_from))
    stable.update(label=stable_label, file=stable_target.name, sha256=sha256(stable_target))
    records.append(stable)

    for label, commit, mixins, asset in BUILDS_263:
        print(f"== {label} ==")
        records.append(repackage_263(label, commit, mixins, asset, out))

    records.sort(key=lambda record: record["label"])
    (out / "builds.json").write_text(json.dumps(records, indent=2) + "\n")
    with (out / "SHA256SUMS").open("w") as sums:
        for record in records:
            sums.write(f"{record['sha256']}  {record['file']}\n")
    print("\n| Package | Horizon build | Minecraft | Size | SHA-256 |")
    print("|---|---|---|---:|---|")
    for record in records:
        print(
            f"| {record['file']} | `{record['build'][:7]}` | {record['game']} | "
            f"{record['size']} | `{record['sha256']}` |"
        )


if __name__ == "__main__":
    main()
