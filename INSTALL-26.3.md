# Playing the 26.3 packages on the current launcher (place, click, built)

Both 26.3 packages build on a stock current launcher with no errors, with no
cargo, no checkout and no game build on your side. This was re-verified end to
end on launcher **0.2.140** (the release of 2026-12-27): the 11-22 package
built in 13 s and was selected as `native-f1bb66f-93651476cd12`, the 12-13
package in 14 s as `native-7ec3f5b-d12daa222565`, both with `left_out: []`
(nothing skipped) — the same build tags this route produced on launcher
0.2.139.

Why it works: the launcher's patch stage reads the game source it builds
against from Horizon's signed releases list, and the current list only pins the
26.4.1 game sources. But the launcher checks **first** for an installed
developer build's own source snapshot (`launcher/src/native_mods.rs`: "a
developer install's commit is in no releases list: its own snapshot is the
source"). Each package below ships exactly that: a `developer-*` version
folder holding the official Horizon repository's source at the official
commit the package pins. The launcher reads it like one its own developer
install made. The source is the official repository's content at that commit
— nothing modified.

## What is in each zip (as fixed in 0.1.0)

- `developer.json` — `{"revision": "<the full commit the .hmod pins>"}`.
- `developer-source.tar` — the official repository's content at that commit
  in the **flat** layout `git archive` writes (content at the archive root, no
  `horizon-<commit>/` top folder). The launcher unpacks a developer snapshot
  as-is into its source folder and reads the repository root there; the
  nested GitHub-codeload layout does not work. The 11-22 zip shipped nested
  before this fix; the 12-13 zip was already flat.
- `research-lock.json` — the repository's own committed file at that commit
  (Minecraft 26.3, `java_major` 25, the pinned Mojang client and server
  SHA-1s). Both zips first shipped a stripped `{"minecraft":{"version":"26.3"}}`,
  which the launcher's prepare step refuses ("research-lock.json has no
  java_major"); fixed.
- `.installed` — the mark a complete version folder ends with.

## Steps

1. Download the source zip for the package you want, from this release:
   - 11-22: `fola-maps-26.3-source-11-22.zip`
   - 12-13: `fola-maps-26.3-source-12-13.zip`

2. Unzip it into the launcher's **versions** folder, so the folder
   `developer-fola1122` (or `developer-fola1213`) sits beside your installed
   `nightly-…` (or `v…`) version folders:
   - Linux: `~/.local/share/horizon-launcher/versions/`
   - Windows: `%APPDATA%\horizon-launcher\versions\` (or the folder your
     portable launcher keeps `versions/` in)
   - macOS: `~/Library/Application Support/horizon-launcher/versions/`

   Unzipped, it must look like:
   ```
   versions/developer-fola1122/.installed
   versions/developer-fola1122/developer.json
   versions/developer-fola1122/developer-source.tar
   versions/developer-fola1122/research-lock.json
   ```

3. Give the developer build its prepared Minecraft data — the same data the
   nightly you already play was prepared with. Copy the prepared folder of
   that nightly into the developer folder (Linux/macOS):
   ```
   mkdir -p versions/developer-fola1122/.local/horizon-client
   cp -r versions/nightly-2026-11-22-f1bb66f/.local/horizon-client/26.3 \
         versions/developer-fola1122/.local/horizon-client/
   ```
   (for the 12-13 package, copy from `nightly-2026-12-13-7ec3f5b` into
   `developer-fola1213`; on Windows, copy the `26.3` folder in Explorer from
   `<nightly>\.local\horizon-client\` to `developer-fola1122\.local\horizon-client\`).
   Without this, the build stops with "developer-fola… is not prepared yet";
   `horizon-launcher prepare --version developer-fola1122` (your own
   Minecraft 26.3, or a signed-in account) is the alternative. The build
   itself does not read this data; the game you then play does.

4. The `.hmod` of that date (`FolaMaps-0.1.0-nightly-11-22-26.hmod` or
   `FolaMaps-0.1.0-nightly-12-13-26.hmod` from this release) goes into your
   instance's `horizon-native-mods/` folder, and `horizon-mods.txt` gets
   `mod.folamaps:true` (0.1.1's id; 0.1.0 used `mod.fola_maps:true`) — the Mods page of the launcher does both when you
   install it there.

5. Build: either the launcher's own native-mods build for the instance (the
   developer source folder is found by its pinned revision, whatever version
   the instance plays), or the one-line form that was verified:
   ```
   horizon-launcher native-build --instance <NAME> --version developer-fola1122 --trust-native-code
   ```
   (or `developer-fola1213` for the 12-13 package). The instance then plays
   the build that command selects.

6. Play. The instance plays the native build of that 26.3 revision.

## Notes

- The first build downloads the mod tools for that revision (the pinned SDK
  slices, ~250 MB): the engine slice is still served for these revisions —
  verified.
- The base the instance plays should be a version with the same game version
  (26.3): the `research-lock.json` in the folder names 26.3 for its
  resources.
- Remove the `developer-fola…` folder and the route is gone again; keep it
  and later builds of that revision reuse it. Nothing signed the folder's
  contents: the source is the official repository's own at the pinned commit,
  and anyone can verify the tar against the same commit's GitHub archive.
- The verified stages on 0.2.140, in order: mod tools fetched (246/260 MB),
  "Prebuilt game: only the mods compile (optimized)", Rust 1.99.1 (downloaded
  once), "Compiling fola_maps (1 of 1)", "Applying the mixins", the patch
  compile, "Installing the build", "Your mods are built (took 13 s / 14 s)";
  the installed `native-mods.json` names the developer base, the pinned
  horizon commit, mixins `e59da90`, `route: prebuilt` and `left_out: []`.
- A later Horizon releases list that pins these revisions again makes the
  plain route work and this helper unnecessary.
