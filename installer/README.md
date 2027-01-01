# Fola Maps setup scripts

One script per device, and nothing to install first: each one asks three
questions, then **builds the picked Fola Maps package into the picked
Horizon build for you** — the version folder with Fola Maps compiled in is
what the launcher's Play button then starts. You compile nothing, enable
nothing, and no file is left in your instances.

| Your device | Script | How to get and run it |
| --- | --- | --- |
| Linux, macOS | `fola-maps-install.sh` | `curl -fsSL https://raw.githubusercontent.com/xrejenx/FolaMaps/main/installer/fola-maps-install.sh \| bash` — or download the file and `bash fola-maps-install.sh` |
| Windows (PowerShell) | `fola-maps-install.ps1` | `curl.exe -fsSL -o fola-maps-install.ps1 https://raw.githubusercontent.com/xrejenx/FolaMaps/main/installer/fola-maps-install.ps1` then `powershell -ExecutionPolicy Bypass -File .\fola-maps-install.ps1` |
| Windows (double-click or cmd) | `fola-maps-install.bat` | download it, then double-click it (or run it from `cmd`) |

## What it asks, and what it does

The script asks three things, in this order:

1. **Minecraft version** — `1 | Minecraft 26.4.1` or `2 | Minecraft 26.3`.
2. **Channel** — `1 | Nightly` or `2 | Stable` (the Stable channel serves 26.4.1 only; picking Stable on 26.3 sends you back to this step).
3. **The packages** — a numbered menu of that channel's builds, like
   `1 | Nightly-26.4.1-12-31-b7fad5b`. Type the numbers you want separated
   by spaces — `1 3 5` builds packages 1, 3 and 5 — or `all`.

After that it needs no further input. For every picked package it:

1. picks the game version to build on: **your installed nightly** of that
   build when there is one, otherwise the build's **source zip** from the
   FolaMaps 0.1.1 release (sha256-checked) unzipped as its `developer-*`
   version folder into the launcher's `versions` folder — the route
   [native/INSTALL-SOURCE-ZIPS.md](../native/INSTALL-SOURCE-ZIPS.md)
   documents, which makes the package build on any launcher version, even
   after Horizon's releases list rotates the build out;
2. copies the **Minecraft data** the version folder needs from an installed
   version of the same build (and says which one; if there is none, it
   writes the two stub files the launcher's build check needs and tells you
   the `horizon-launcher prepare` line to run before playing);
3. downloads the package's **`.hmod`** (sha256-checked) — as the build
   input only: it is unpacked beside the launcher download, never dropped
   into your instances;
4. runs the **build itself** through `horizon-launcher native-build …
   --trust-native-code` — the launcher compiles the package into the game
   and **selects the built version**, so the instance then plays it with
   Fola Maps built in. When the launcher's command line is not on PATH,
   the script fetches Horizon's own portable launcher from Horizon's
   releases (kept in the data folder for next time).

Both routes were verified end to end on a real Linux machine with the real
launcher: the 26.3 source-zip route built `native-f1bb66f-ddfdf554ec03`
(base `developer-fola1122`, route `prebuilt`, nothing left out), and the
26.4.1 engine route built `native-b7fad5b-53fb5d6c15d1` from the installed
nightly in 106 s.

Re-running the script is safe: installed version folders are detected and
skipped, and the launcher download is reused. The pipe form re-runs the
downloaded script with your terminal as its stdin, so the three questions
still reach you; the plain download-then-run form works everywhere too.

## Requirements and knobs

- **Linux**: `bash`, `curl`, and `unzip` (or a bsdtar `tar`) for the source
  zips. Building the game also needs the compiler and audio/device
  headers — the launcher stops and names them if missing; on Debian/Ubuntu
  that's `sudo apt-get install -y build-essential pkg-config libasound2-dev
  libudev-dev`.
- **macOS**: `bash`, `curl`, `unzip` (all in the box).
- **Windows**: Windows 10 1803 or newer — `curl.exe`, `tar.exe`,
  `certutil` and `robocopy` are all in the box.
- The launcher's data folder is found per platform
  (`~/.local/share/horizon-launcher` on Linux, `%APPDATA%\horizon-launcher`
  on Windows, `~/Library/Application Support/horizon-launcher` on macOS);
  `HORIZON_LAUNCHER_HOME` is honoured when the launcher was started with
  one, and `FOLAMAPS_DATA_DIR` overrides the folder outright.
- `FOLAMAPS_NO_BUILD=1` installs the version folder and Minecraft data
  only, and prints what to run to build later.
- The first build of a Horizon build downloads the launcher's Rust and mod
  tools (about 2 GB total, kept for later builds of the same build).
