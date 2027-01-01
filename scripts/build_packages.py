#!/usr/bin/env python3
"""Build every Fola Maps 0.1.1 native package.

The 26.4.1 packages are built from native/ against each Horizon build's
signed SDK. The two 26.3 packages keep their 0.1.0 source (that source
predates the 26.4.1 game changes): they are taken from the 0.1.1 release as
shipped and checked again.

`cargo horizon-mod check` only compiles the mod crate: it cannot compile the
code the mod injects into the game. Run scripts/verify_native_build.py on the
packages afterwards to build each one with Horizon's own launcher, which is
the build players run.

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

# label, horizon commit, engine tag (the name of the installed Horizon build
# whose signed SDK `cargo horizon-mod check` fetches), source overlay (a folder
# under overlays/ copied over the project for these builds, or None), and
# whether the build predates the Dec 31 split of game.rs (see RENDER_FRAME).
BUILDS_264 = [
    ("nightly-01-01-0632bb9", "0632bb989214233e82dcd837950a521c15d97d02", "nightly-2027-01-01-0632bb9", None, False),
    ("nightly-12-31-b7fad5b", "b7fad5b4222906033b3a3621924169e9256b1eee", "nightly-2026-12-31-b7fad5b", None, False),
    ("nightly-12-30-66610a2", "66610a21ef0f07dd79a9c333f58d96a10c3b4186", "nightly-2026-12-30-66610a2", None, True),
    ("nightly-12-29-fbf1ec3", "fbf1ec3bd1fa6b7749fb4e9c66f58f94a2e6c5b6", "nightly-2026-12-29-fbf1ec3", None, True),
    ("nightly-12-28-a397cae", "a397caeaceaf33013856fcc42e439022effa5edb", "nightly-2026-12-28-a397cae", "up-to-dec-28", True),
    ("nightly-12-28-0ee5716", "0ee5716f88bfaa425dfff7755b64244b5e99f17d", "nightly-2026-12-28-0ee5716", "up-to-dec-28", True),
    ("nightly-12-27-32847fd", "32847fd831fbc510add5a2596e3350a8df2d0790", "nightly-2026-12-27-32847fd", "up-to-dec-28", True),
    ("nightly-12-27-050b304", "050b30414bdb49c022cc73e0bcdee6af25f6ea6a", "nightly-2026-12-27-050b304", "up-to-dec-28", True),
    ("nightly-12-25", "0342a42bd8279d6d5ba4b06ef6f3271b797f5667", "nightly-2026-12-25-0342a42", "up-to-dec-28", True),
    ("nightly-12-24", "ee172b7b26ebc080a62d0914363e5e3c4de68c84", "nightly-2026-12-24-ee172b7", "up-to-dec-28", True),
]
OVERLAYS = ROOT / "overlays"
# The Dec 31 build (b7fad5b) split game.rs into files its build script mounts,
# and the function the map-render-only mixin targets moved with its file. The
# project names the newer path; a build before the split gets the former one.
RENDER_FRAME = (
    "horizon_client::game::game_render_frame::Game::render_frame",
    "horizon_client::game::Game::render_frame",
)
# The same build made the block registry a value the save functions borrow
# (`decode_with` and `encode_with` take `&BlockRegistry`, and a closure that
# outlives the game clones it); before it the registry was `Copy` and they
# took it by value. The project names the newer form; a build before the
# split gets the former one, in these files only.
BY_VALUE_REGISTRY = {
    "src/client.rs": [("game.pack.assets.registry.clone()", "game.pack.assets.registry", 1)],
    "src/save_scan.rs": [
        ("game.pack.assets.registry.clone()", "game.pack.assets.registry", 1),
        ("decode_with(&nbt, &registry,", "decode_with(&nbt, registry,", 1),
    ],
    "src/orbit_terrain.rs": [("&ctx.assets.registry", "ctx.assets.registry", 2)],
}

# The Stable channel serves the newest Nightly of the week of Dec 21,
# which is the 12-24 build ee172b7. It is the same package under the
# Stable name.
STABLE = ("stable-Week-Of-Dec-21", "nightly-12-24")

# label, horizon commit, mixins, package on the 0.1.1 release. Horizon's
# releases list no longer pins these game sources, so the launcher builds them
# only by the developer route (INSTALL-SOURCE-ZIPS.md); the source inside the
# packages stays as shipped.
BUILDS_263 = [
    (
        "nightly-12-13",
        "7ec3f5b46c2cd06bff377e8080bffef3e7edff19",
        "e59da9094f0c2fdda6c627fe9eff22dec6a906f0",
        "FolaMaps-0.1.1-nightly-12-13-26.hmod",
    ),
    (
        "nightly-11-22",
        "f1bb66f353cf67f2aa4665293fc75c8d91186fc7",
        "e59da9094f0c2fdda6c627fe9eff22dec6a906f0",
        "FolaMaps-0.1.1-nightly-11-22-26.hmod",
    ),
]
RELEASE_011 = "https://github.com/xrejenx/FolaMaps/releases/download/0.1.1"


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


def copy_native(destination: Path, overlay: str | None) -> None:
    shutil.copytree(
        NATIVE,
        destination,
        ignore=shutil.ignore_patterns(".horizon", "target", "*.hmod"),
    )
    if overlay:
        # The files an older family of builds needs, over the project's own.
        shutil.copytree(OVERLAYS / overlay, destination, dirs_exist_ok=True)


def build_264(label: str, commit: str, tag: str, overlay: str | None, before_split: bool, out: Path) -> dict:
    with tempfile.TemporaryDirectory(prefix="folamaps-build-") as temp:
        project = Path(temp) / "native"
        copy_native(project, overlay)
        manifest = project / "horizon-mod.toml"
        text = manifest.read_text()
        text, count = re.subn(r'^horizon = "[0-9a-f]+"$', f'horizon = "{commit}"', text, flags=re.M)
        if count != 1:
            raise SystemExit(f"could not repin {manifest}")
        if before_split:
            newer, former = RENDER_FRAME
            if text.count(f'target = "{newer}"') != 1:
                raise SystemExit(f"could not find the {newer} target in {manifest}")
            text = text.replace(f'target = "{newer}"', f'target = "{former}"')
            for file, rewrites in BY_VALUE_REGISTRY.items():
                path = project / file
                source = path.read_text()
                for newer, former, count in rewrites:
                    if source.count(newer) != count:
                        raise SystemExit(f"expected {count} `{newer}` in {file}, found {source.count(newer)}")
                    source = source.replace(newer, former)
                path.write_text(source)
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
            "tag": tag,
            "game": "26.4.1",
            "file": target.name,
            "size": target.stat().st_size,
            "sha256": sha256(target),
            "source": "native/" + (f" + overlays/{overlay}" if overlay else ""),
        }


def fetch_263(label: str, commit: str, mixins: str, asset: str, out: Path) -> dict:
    """The 26.3 packages as the 0.1.1 release ships them, checked again, with
    the current README, author and icon inside: their own source predates the
    26.4.1 game changes and stays as shipped, while the README, the author
    line and the icon are documentation and branding."""
    request = urllib.request.Request(
        f"{RELEASE_011}/{asset}", headers={"User-Agent": "folamaps-build"}
    )
    with urllib.request.urlopen(request) as response:
        source = response.read()
    with tempfile.TemporaryDirectory(prefix="folamaps-263-") as temp:
        archive = Path(temp) / asset
        archive.write_bytes(source)
        with zipfile.ZipFile(archive) as zip_file:
            manifest = zip_file.read("horizon-mod.toml").decode()
            entries = {name: zip_file.read(name) for name in zip_file.namelist()}
        if f'horizon = "{commit}"' not in manifest:
            raise SystemExit(f"{label}: the 0.1.1 package is pinned to another build")
        if f'mixins = "{mixins}"' not in manifest:
            raise SystemExit(f"{label}: the 0.1.1 package uses another mixins revision")
        old_authors = 'authors = ["Kadir (maintainer)"]'
        if manifest.count(old_authors) != 1:
            raise SystemExit(f"{label}: the 0.1.1 package does not name Kadir (maintainer)")
        entries["horizon-mod.toml"] = manifest.replace(
            old_authors, 'authors = ["Fola (maintainer)"]'
        ).encode()
        entries["README.md"] = (NATIVE / "README.md").read_bytes()
        entries["icon.png"] = (NATIVE / "icon.png").read_bytes()
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as zip_file:
            for name, data in entries.items():
                zip_file.writestr(name, data)
        package_check(archive)
        target = out / asset
        shutil.copy2(archive, target)
    return {
        "label": label,
        "build": commit,
        "game": "26.3",
        "file": target.name,
        "size": target.stat().st_size,
        "sha256": sha256(target),
        "source": "0.1.1 package as shipped, with the Fola author, README and icon (developer route)",
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=str(ROOT / "dist"))
    args = parser.parse_args()
    out = Path(args.out).resolve()
    out.mkdir(parents=True, exist_ok=True)

    records = []
    for label, commit, tag, overlay, before_split in BUILDS_264:
        print(f"== {label} ==")
        records.append(build_264(label, commit, tag, overlay, before_split, out))

    stable_label, stable_from = STABLE
    stable_source = out / f"FolaMaps-0.1.1-{stable_from}-26.hmod"
    stable_target = out / f"FolaMaps-0.1.1-{stable_label}.hmod"
    shutil.copy2(stable_source, stable_target)
    stable = dict(next(r for r in records if r["label"] == stable_from))
    stable.update(label=stable_label, file=stable_target.name, sha256=sha256(stable_target))
    records.append(stable)

    for label, commit, mixins, asset in BUILDS_263:
        print(f"== {label} ==")
        records.append(fetch_263(label, commit, mixins, asset, out))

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
    print(
        "\nNow build each package with Horizon's launcher, the build players run: "
        "python3 scripts/verify_native_build.py"
    )


if __name__ == "__main__":
    main()
