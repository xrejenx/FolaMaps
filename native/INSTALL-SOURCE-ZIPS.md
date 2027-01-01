# Building any package when Horizon's list no longer pins its build

Every `.hmod` in this release pins one Horizon game commit. While Horizon's
signed releases list pins that commit, the launcher builds the package
directly, with nothing from here but the `.hmod`. When the list rotates the
commit out — which is what happened to the two 26.3 builds — the package can
still be built, because the launcher checks **first** for an installed
developer build's own source snapshot (`launcher/src/native_mods.rs`: "a
developer install's commit is in no releases list: its own snapshot is the
source"). A source zip in this release is exactly that snapshot, the same
form the 26.3 zips have shipped since 0.1.0, now for every build.

You only need a zip when the launcher refuses the package with
"`horizon@<commit>` is a source Horizon's releases list doesn't pin". Today
every package below builds directly; the zips are the fallback for the day
the list moves on.

## Which zip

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

## What is in each zip

- `developer.json` — `{"revision": "<the full commit the .hmod pins>"}`.
- `developer-source.tar` — the official Horizon repository's content at that
  commit, in the **flat** layout `git archive` writes (content at the archive
  root, no top folder; `scripts/source_zips.py` in this repository makes the
  zips, and the tar is `git archive <commit>` of `horizon-rust/horizon`).
- `research-lock.json` — the repository's own committed file at that commit.
- `.installed` — the mark a complete version folder ends with.

## Steps

1. Download the zip for your package and unzip it into the launcher's
   **versions** folder, so the `developer-fola…` folder sits beside your
   installed `nightly-…` version folders:
   - Linux: `~/.local/share/horizon-launcher/versions/`
   - Windows: `%APPDATA%\horizon-launcher\versions\` (or the folder your
     portable launcher keeps `versions/` in)
   - macOS: `~/Library/Application Support/horizon-launcher/versions/`

   Unzipped, it must look like:
   ```
   versions/developer-fola1224/.installed
   versions/developer-fola1224/developer.json
   versions/developer-fola1224/developer-source.tar
   versions/developer-fola1224/research-lock.json
   ```

2. Give the developer build its prepared Minecraft data — the same data the
   version you already play was prepared with. Copy that version's prepared
   folder into the developer folder, e.g. for the 12-24 package (Linux/macOS):
   ```
   mkdir -p versions/developer-fola1224/.local/horizon-client
   cp -r versions/nightly-2026-12-24-ee172b7/.local/horizon-client/26.4.1 \
         versions/developer-fola1224/.local/horizon-client/
   ```
   (the game version inside `horizon-client/` must match the one the zip's
   `research-lock.json` names). Without this the build stops with
   "developer-fola… is not prepared yet";
   `horizon-launcher prepare --version developer-fola1224` (your own
   Minecraft, or a signed-in account) is the alternative. The build itself
   does not read this data; the game you then play does.

3. The `.hmod` goes into your instance's `horizon-native-mods/` folder and
   `horizon-mods.txt` gets `mod.folamaps:true` — the launcher's Mods page does
   both when you install it there.

4. Build: either the launcher's own native-mods build for the instance (the
   developer source folder is found by its pinned revision, whatever version
   the instance plays), or the one-line form:
   ```
   horizon-launcher native-build --instance <NAME> --version developer-fola1224 --trust-native-code
   ```
   The instance then plays the build that command selects.

## Notes

- The first build downloads the mod tools for that revision (the pinned SDK
  slices, about 300 MB) and the launcher's Rust once.
- The base the instance plays should be a version with the same game version
  as the package (26.4.1 or 26.3): the `research-lock.json` in the folder
  names the version its resources need.
- Remove the `developer-fola…` folder and the route is gone again; keep it and
  later builds of that revision reuse it. Nothing signed the folder's
  contents: the source is the official repository's own at the pinned commit,
  and anyone can verify the tar against the same commit's GitHub archive.
- A later Horizon releases list that pins the revision again makes the plain
  route work and the zip unnecessary.
- The 26.3 route was verified end to end on launcher 0.2.140 and 0.2.179
  (INSTALL-26.3.md); the 26.4.1 zips are the same folder form, and the
  12-24 one was verified end to end on launcher 0.2.181 (VALIDATION.md).
