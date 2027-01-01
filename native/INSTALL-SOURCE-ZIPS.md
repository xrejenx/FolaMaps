# Installing a source zip

Every `.hmod` in this repository pins one Horizon game build. While Horizon's signed releases list still pins that build, the launcher compiles the package directly and you need nothing but the `.hmod` itself. When the list rotates the build out — the two 26.3 builds are already there — the launcher refuses the package with:

```
horizon@<commit> is a source Horizon's releases list doesn't pin
```

That is what the source zip next to each package is for. A developer install's commit is in no releases list, so the launcher uses the version folder's **own source snapshot** as the game source. The zip is exactly that snapshot: unzip it into the launcher's versions folder and the package builds again, on any launcher version, forever.

## 0. Or let a script do all of this

The [installer scripts](../installer/README.md) do this route for you and then build: pick 26.3 or 26.4.1, pick Nightly or Stable, type the numbers of the packages you want (`1 3 5`), and the script downloads each source zip, checks its sha256, unzips it into the versions folder, copies the Minecraft data, and runs the `native-build` itself — with the package unpacked for the build, so nothing is left in your instances. The version the build selects is the one Play then starts. The steps below are the same route, spelled out for doing it by hand.

## 1. Pick your zip

| Package | Source zip | Folder it unzips to |
|---|---|---|
| nightly-01-01-0632bb9 | `fola-maps-26.4.1-source-01-01-0632bb9.zip` | `developer-fola0101-0632bb9` |
| nightly-12-31-b7fad5b | `fola-maps-26.4.1-source-12-31-b7fad5b.zip` | `developer-fola1231-b7fad5b` |
| nightly-12-30-66610a2 | `fola-maps-26.4.1-source-12-30-66610a2.zip` | `developer-fola1230-66610a2` |
| nightly-12-29-fbf1ec3 | `fola-maps-26.4.1-source-12-29-fbf1ec3.zip` | `developer-fola1229-fbf1ec3` |
| nightly-12-28-a397cae | `fola-maps-26.4.1-source-12-28-a397cae.zip` | `developer-fola1228-a397cae` |
| nightly-12-28-0ee5716 | `fola-maps-26.4.1-source-12-28-0ee5716.zip` | `developer-fola1228-0ee5716` |
| nightly-12-27-32847fd | `fola-maps-26.4.1-source-12-27-32847fd.zip` | `developer-fola1227-32847fd` |
| nightly-12-27-050b304 | `fola-maps-26.4.1-source-12-27-050b304.zip` | `developer-fola1227-050b304` |
| nightly-12-25 | `fola-maps-26.4.1-source-12-25.zip` | `developer-fola1225` |
| nightly-12-24 and stable-Week-Of-Dec-21 | `fola-maps-26.4.1-source-12-24.zip` (the same game build) | `developer-fola1224` |
| nightly-12-13 | `fola-maps-26.3-source-12-13.zip` | `developer-fola1213` |
| nightly-11-22 | `fola-maps-26.3-source-11-22.zip` | `developer-fola1122` |

Each zip holds the `developer-…` folder:

- `developer.json` — `{"revision": "<the full game commit the .hmod pins>"}`.
- `developer-source.tar` — the official Horizon repository's content at that commit, in the flat layout `git archive` writes.
- `research-lock.json` — the repository's own committed file at that commit.
- `.installed` — the mark a complete version folder ends with.

## 2. Unzip it into the launcher's versions folder

- Linux: `~/.local/share/horizon-launcher/versions/`
- Windows: `%APPDATA%\horizon-launcher\versions\`
- macOS: `~/Library/Application Support/horizon-launcher/versions/`

The folder must sit beside your installed `nightly-…` versions:

```
versions/developer-fola1224/.installed
versions/developer-fola1224/developer.json
versions/developer-fola1224/developer-source.tar
versions/developer-fola1224/research-lock.json
```

## 3. Give the developer build its Minecraft data

Copy the prepared folder of a version you already play with the same Minecraft version (26.4.1 or 26.3 — the zip's `research-lock.json` names it), for example on Linux:

```
mkdir -p versions/developer-fola1224/.local/horizon-client
cp -r versions/nightly-2026-12-24-ee172b7/.local/horizon-client/26.4.1 \
      versions/developer-fola1224/.local/horizon-client/
```

Without this the build stops with "`developer-fola…` is not prepared yet". `horizon-launcher prepare --version developer-fola1224` (your own Minecraft, or a signed-in account) does the same. The build itself does not read this data; the game you then play does.

## 4. Install the package and build

Put the `.hmod` in your instance's `horizon-native-mods/` folder and enable the mod (the launcher's Mods page does both). Then build native mods for the instance — or from a terminal:

```
horizon-launcher native-build --instance <NAME> --version developer-fola1224 --trust-native-code
```

The instance plays the build that command selects.

## Notes

- The first build of a revision downloads its mod tools (about 300 MB) and the launcher's Rust once; later builds of the same revision reuse them.
- Nothing about the folder is signed: the source tar is the official repository's own content at the pinned commit, so anyone can verify it against the same commit on GitHub.
- A later Horizon releases list that pins the build again makes the plain route work and the zip unnecessary.
- Delete the `developer-…` folder and the route is gone again.
