# Fola Maps setup scripts

One script per device, and nothing to install first: each one downloads a
Fola Maps package and the Horizon build it needs with curl, checks every
download against the sha256 the [0.1.1 release](https://github.com/xrejenx/FolaMaps/releases/tag/0.1.1)
publishes, and puts everything where the launcher reads it.

| Your device | Script | How to get and run it |
| --- | --- | --- |
| Linux, macOS | `fola-maps-install.sh` | `curl -fsSL -o fola-maps-install.sh https://raw.githubusercontent.com/xrejenx/FolaMaps/main/installer/fola-maps-install.sh && bash fola-maps-install.sh` |
| Windows (PowerShell) | `fola-maps-install.ps1` | `curl.exe -fsSL -o fola-maps-install.ps1 https://raw.githubusercontent.com/xrejenx/FolaMaps/main/installer/fola-maps-install.ps1` then `powershell -ExecutionPolicy Bypass -File .\fola-maps-install.ps1` |
| Windows (double-click or cmd) | `fola-maps-install.bat` | download it, then double-click it (or run it from `cmd`) |

## What it asks, and what it does

The script asks three things, in this order:

1. **Minecraft version** — `1 | Minecraft 26.4.1` or `2 | Minecraft 26.3`.
2. **Channel** — `1 | Nightly` or `2 | Stable` (the Stable channel serves 26.4.1 only; picking Stable on 26.3 sends you back to this step).
3. **The packages** — a numbered menu of that channel's builds, like
   `1 | Nightly-26.4.1-12-31-b7fad5b`. Type the numbers you want separated
   by spaces — `1 3 5` installs packages 1, 3 and 5 — or `all`.

After that it needs no further input. For every picked package it:

1. downloads the build's **source zip** from the FolaMaps 0.1.1 release and
   checks its sha256;
2. unzips its `developer-*` folder into the launcher's `versions` folder —
   the route [native/INSTALL-SOURCE-ZIPS.md](../native/INSTALL-SOURCE-ZIPS.md)
   documents, which makes the package build on any launcher version, even
   after Horizon's releases list rotates the build out;
3. copies the **Minecraft data** the version folder needs from an installed
   version of the same build (and says which one; if there is none, it
   writes the two stub files the launcher's build check needs and tells you
   the `horizon-launcher prepare` line to run before playing);
4. puts the package's **`.hmod`** into every Horizon instance's
   `horizon-native-mods` folder;
5. **builds** it with `horizon-launcher native-build … --trust-native-code`
   when the launcher's command line is on PATH, and otherwise prints the
   exact command to run later.

Re-running the script is safe: installed version folders and matching
`.hmod` files are detected and skipped.

## Requirements and knobs

- **Linux / macOS**: `bash`, `curl`, and `unzip` (or a bsdtar `tar`).
- **Windows**: Windows 10 1803 or newer — `curl.exe`, `tar.exe`,
  `certutil` and `robocopy` are all in the box.
- The launcher's data folder is found per platform
  (`~/.local/share/horizon-launcher` on Linux, `%APPDATA%\horizon-launcher`
  on Windows, `~/Library/Application Support/horizon-launcher` on macOS);
  `HORIZON_LAUNCHER_HOME` is honoured when the launcher was started with
  one, and `FOLAMAPS_DATA_DIR` overrides the folder outright.
- `FOLAMAPS_NO_BUILD=1` installs the version folders and packages without
  compiling.
- The first build of a Horizon build downloads the launcher's Rust and mod
  tools, about 300 MB, kept for later builds of the same build.
