# FolaMaps

Fork of Kadir's Map for newer Horizon builds, supporting older ones as well. Original: https://github.com/groznen95/trailgrid

0.1.1 adds the Horizon builds from Dec 27 to Jan 1 — `050b304`, `32847fd`, `0ee5716` and `a397cae` (Dec 27 and 28), `fbf1ec3` (Dec 29), `66610a2` (Dec 30), `b7fad5b` (Dec 31) and `0632bb9` (Jan 1), all Minecraft 26.4.1 — the new animated Fola Maps logo, and the `folamaps` mod id. The WebAssembly edition is removed: the mod cannot be ported to wasm, so no wasm package ships.

**2027-01-01: the eight 26.4.1 packages for the builds up to Dec 28 were replaced, and the Dec 29, Dec 30 and Dec 31 packages were added.** The packages first uploaded on Dec 29 for the builds up to Dec 28 did not build in the launcher: the Rust package was named `FolaMaps`, so the patched game could not link the mod's code, and the mod's settings did not know the game's text setting kinds from Dec 27 on. The packages now on this release build in Horizon's launcher (0.2.179) for every build below, with nothing left out. If you downloaded a 26.4.1 package before this date, download it again.

**2027-01-01 (later): every package now has a source zip** — `fola-maps-<game>-source-<build>.zip`, one per Horizon build, and the Jan 1 (`0632bb9`) package is added. While Horizon's releases list pins a build, its package builds directly and needs no zip. When the list rotates a build out (as it did to the 26.3 builds), its zip carries the build's own source snapshot for the launcher's developer route: unzip it into the launcher's `versions/` folder, copy the prepared game data from the version you play into it, and build — [INSTALL-SOURCE-ZIPS.md](native/INSTALL-SOURCE-ZIPS.md) in the repository has the exact steps. The Stable package shares the 12-24 zip (the same game build).

## Packages

| Package | Horizon build | Minecraft | Native build |
|---|---|---|---|
| nightly-01-01-0632bb9 | `0632bb9` | 26.4.1 | builds in the launcher |
| nightly-12-31-b7fad5b | `b7fad5b` | 26.4.1 | builds in the launcher |
| nightly-12-30-66610a2 | `66610a2` | 26.4.1 | builds in the launcher |
| nightly-12-29-fbf1ec3 | `fbf1ec3` | 26.4.1 | builds in the launcher |
| nightly-12-28-a397cae | `a397cae` | 26.4.1 | builds in the launcher |
| nightly-12-28-0ee5716 | `0ee5716` | 26.4.1 | builds in the launcher |
| nightly-12-27-32847fd | `32847fd` | 26.4.1 | builds in the launcher |
| nightly-12-27-050b304 | `050b304` | 26.4.1 | builds in the launcher |
| nightly-12-25 | `0342a42` | 26.4.1 | builds in the launcher |
| nightly-12-24 | `ee172b7` | 26.4.1 | builds in the launcher |
| stable-Week-Of-Dec-21 | `ee172b7` via Stable | 26.4.1 | builds in the launcher |
| nightly-12-13 | `7ec3f5b` | 26.3 | with the source zip below: builds with no errors (verified end to end) |
| nightly-11-22 | `f1bb66f` | 26.3 | with the source zip below: builds with no errors (verified end to end) |

The two 26.3 packages build on a stock current launcher without building the game: unzip the source zip for the package (`fola-maps-26.3-source-11-22.zip` / `fola-maps-26.3-source-12-13.zip`) into the launcher's `versions/` folder, copy the prepared `26.3` data from the nightly you play into the developer folder, put the `.hmod` in the instance's `horizon-native-mods/`, and build — `INSTALL-26.3.md` in this repository has the exact steps. Both routes were re-verified end to end on launcher 0.2.140 in a clean home on the zips as now shipped: the 11-22 package built in 13 s and was selected as `native-f1bb66f-93651476cd12`, the 12-13 one in 14 s as `native-7ec3f5b-d12daa222565`, both with nothing left out. If a later Horizon releases list pins their builds again, both packages build directly, unchanged.

The 26.4.1 packages compile directly in the launcher because their game sources are pinned by Horizon's signed releases. Download the package for your build and put it in the instance's `horizon-native-mods/` folder, then build native mods for that instance.

The new logo is the Fola Maps wordmark with the mod's gold waypoint ring pulse: `icon.png` is a 386×386 APNG (1.40 s loop) and `icon.svg` carries the same pulse in SMIL. The 26.3 packages use a static frame of the new logo so the older 26.3 launcher can read them. The mod id is now `folamaps`; 0.1.0 used `fola_maps`. Copy your data as described in the README. The 26.3 packages keep the `fola_maps` id so existing 26.3 profiles keep their maps.

WebAssembly: this mod cannot be built as a wasm mod — it is built on ten `[[native.module]]` rows and up to 26 `[[native.mixin]]` rows per package, and a Horizon mod carries native code or WebAssembly, never both. The wasm edition was removed in 0.1.1; no wasm package ships.

See VALIDATION.md in the repository for the full build and fix record.