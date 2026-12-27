# Playing the 26.3 packages on the current launcher (place, click, built)

Both 26.3 packages build on a stock current launcher (0.2.139, the release of 2026-12-26),
with no cargo, no checkout and no game build on your side. This was verified end to end:
each package's native build was run on launcher 0.2.139 in a clean launcher home, and the
build completed and was selected (`native-f1bb66f-…` for 11-22, `native-7ec3f5b-…` for
12-13).

Why it works: the launcher's patch stage reads the game source it builds against from
Horizon's signed releases list, and the current list only pins the 26.4.1 game sources.
But the launcher checks **first** for an installed developer build's own source snapshot
(`launcher/src/native_mods.rs`: "a developer install's commit is in no releases list: its
own snapshot is the source"). Each package below ships exactly that: a `developer-*`
version folder holding the official Horizon repository's source at the official commit
the package pins. The launcher reads it like one its own developer install made. The
source is the official repository's content at that commit — nothing modified.

## Steps

1. Download the source zip for the package you want, from this release:
   - 11-22: `fola-maps-26.3-source-11-22.zip`
   - 12-13: `fola-maps-26.3-source-12-13.zip`

2. Unzip it into the launcher's **versions** folder, so the folder
   `developer-fola1122` (or `developer-fola1213`) sits beside your installed
   `nightly-…` (or `v…`) version folders:
   - Linux: `~/.local/share/horizon-launcher/versions/`
   - Windows: `%APPDATA%\horizon-launcher\versions\` (or the folder your portable
     launcher keeps `versions/` in)
   - macOS: `~/Library/Application Support/horizon-launcher/versions/`

   Unzipped, it must look like:
   ```
   versions/developer-fola1122/.installed
   versions/developer-fola1122/developer.json
   versions/developer-fola1122/developer-source.tar
   versions/developer-fola1122/research-lock.json
   ```

3. The `.hmod` of that date (`FolaMaps-0.1.0-nightly-11-22-26.hmod` or
   `FolaMaps-0.1.0-nightly-12-13-26.hmod` from this release) goes into your
   instance's `horizon-native-mods/` folder, and `horizon-mods.txt` gets
   `mod.fola_maps:true` — the Mods page of the launcher does both when you
   install it there.

4. Build: in the launcher's Settings the native-mods build normally starts from
   the instance's own version; with the `.hmod`'s pins in play you can also run
   the one-line form that was verified:
   ```
   horizon-launcher native-build --instance <NAME> --version developer-fola1122 --trust-native-code
   ```
   (or `developer-fola1213` for the 12-13 package). The instance then plays the
   build that command selects.

5. Play. The instance plays the native build of that 26.3 revision.

## Notes

- The first build downloads the mod tools for that revision (the pinned SDK
  slices, ~250 MB): the engine slice is still served for these revisions —
  verified.
- The base the instance plays should be a version with the same game version
  (26.3): the `research-lock.json` in the folder names 26.3 for its resources.
- Remove the `developer-fola…` folder and the route is gone again; keep it and
  later builds of that revision reuse it. Nothing signed the folder's contents:
  the source is the official repository's own at the pinned commit, and anyone
  can verify the tar against the same commit's GitHub archive.
- A later Horizon releases list that pins these revisions again makes the plain
  route work and this helper unnecessary.

## Verification of the zips

- `fola-maps-26.3-source-11-22.zip`: `developer-source.tar` is the Horizon
  repository at `f1bb66f353cf67f2aa4665293fc75c8d91186fc7` (nightly 2026-11-22),
  same as the `.hmod`'s `[native] horizon` pin.
- `fola-maps-26.3-source-12-13.zip`: at `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`
  (nightly 2026-12-13).
- The flat `developer-source.tar` layout (repository content at the archive
  root, no `horizon-<commit>/` top folder) is what the launcher's own developer
  install writes (`git archive HEAD`), and what its source unpack expects.
