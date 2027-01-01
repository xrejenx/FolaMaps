# Fola Maps validation

## 0.1.1
The 0.1.1 packages cover the Horizon builds from Dec 24 to Jan 1 — `ee172b7` (Dec 24), `0342a42` (Dec 25), `050b304`, `32847fd` and `0ee5716` (Dec 27), `a397cae` (Dec 28), `fbf1ec3` (Dec 29), `66610a2` (Dec 30), `b7fad5b` (Dec 31) and `0632bb9` (Jan 1), all Minecraft 26.4.1 — and refresh the 12-13 and 11-22 packages. The Dec 29, Dec 30 and Dec 31 packages were added on 2027-01-01, the Jan 1 package (`0632bb9`) later the same day; the eight 26.4.1 packages first shipped on Dec 29 did not build in the launcher (the first two launcher build fixes below), and their assets on the release were replaced with the rebuilt packages.

The mod id changed from `fola_maps` (the 0.1.0 releases) to `folamaps`: the package checker refuses an id outside `[a-z0-9_]{1,64}`, so `FolaMaps` verbatim is not a valid mod id (`error: horizon-mod.toml: id "FolaMaps" is not [a-z0-9_]{1,64}`); `folamaps` is the closest valid form and the display name stays **Fola Maps**. The assets namespace moved with it (`assets/fola_maps/` → `assets/folamaps/`; the checker refuses files under a package's own old namespace), `runtime::MOD_ID` (and so the mod's data directory `.horizon-mod-data/folamaps/`), the GUI layer id `folamaps:background`, and the log prefixes followed. The Rust package is `fola_maps`, the crate name the sources' injected `::fola_maps::` paths need (the first launcher build fix below; the first 0.1.1 packages named it `FolaMaps`). The 26.3 packages keep the 0.1.0 `fola_maps` id and data directory, so existing 26.3 profiles keep their maps.

The new logo is the Fola Maps wordmark with the mod's gold waypoint ring pulse. `native/icon.png` is a 386×386 APNG (18 stored frames, 1.40 s loop, 175,700 bytes) and `native/icon.svg` carries the same pulse in SMIL. Both files are mode 644; the previous commit had marked them executable, which made the package checker refuse the project with `icon.png: unsupported executable file in a content mod`.

The WebAssembly edition was removed. The mod's map, radar and camera work is built on ten `[[native.module]]` and up to 26 `[[native.mixin]]` rows per build, and a Horizon mod carries native code or WebAssembly, never both; the wasm packages were never a working port. No wasm package ships in 0.1.1.

How the packages are built. `native/` follows the newest Horizon build (its manifest is pinned to `b7fad5b`). A game change that cannot be written once for every build is kept per family: `overlays/up-to-dec-28/` holds the files the builds up to Dec 28 need instead (`src/map_pictures.rs`, without the `pack_only` field), and `scripts/build_packages.py` writes two one-line forms for the builds up to Dec 30 (the mixin target and the registry arguments described below), checks each count, and repins the manifest. The two 26.3 packages are taken from the release as shipped: Horizon's releases list no longer pins their game sources, so the launcher builds them only by the developer route (`BUILDING-26.3.md`).

Build and package validation (cargo-horizon-mod 0.1.0, Rust 1.99.1, Horizon launcher 0.2.179). Every 26.4.1 package was built by `scripts/build_packages.py` against its build's signed SDK and passed `cargo horizon-mod check <file>`. `cargo horizon-mod check` only compiles the mod crate; it cannot compile the code the mod injects into the game ("Cannot scan this mod because it has a [native.module] table"), which is where every failure below was. So every package was then built as a player builds it: `scripts/verify_native_build.py` unpacks the `.hmod`, hands it to Horizon's own launcher (`native-build`, prebuilt route, mixins `4b21053`) and requires "built and selected" with nothing left out. Every 26.4.1 package built that way. Sizes and SHA-256 of the packages as shipped:

| Package | Horizon build | Bytes | SHA-256 | Launcher build |
|---|---|---:|---|---|
| nightly-01-01-0632bb9 | `0632bb9` | 575,574 | `24a97a1560e74fca2dd27cc2835251f96184d83058af502cf2d3135e46b9fdce` | built |
| nightly-12-31-b7fad5b | `b7fad5b` | 575,517 | `649ca9312c49dc67720a89b23814b1daef6ee5273c53e5f4d83163558958a9d0` | built |
| nightly-12-30-66610a2 | `66610a2` | 575,508 | `3b09efc2da421e8c67d3958c3799cebc21ac06a4178215140888d1da7f9cfca2` | built |
| nightly-12-29-fbf1ec3 | `fbf1ec3` | 575,507 | `5952c620b8a5eed6bbe68c482eb4d1d400e7ef671518aca23dda6d489cb84094` | built |
| nightly-12-28-a397cae | `a397cae` | 575,486 | `e120d98150d232c27a8a5393310447446ab6b8b1e63ecf6074b7e4387a441644` | built |
| nightly-12-28-0ee5716 | `0ee5716` | 575,487 | `de2e4dc30fd9a82ca366cc1a595a109b9816d949826fb7dca9b8708b85600c3b` | built |
| nightly-12-27-32847fd | `32847fd` | 575,489 | `95a9681ba1cabdfab3a887a10ec454cf5462a64fee64013800ef2966110a2cff` | built |
| nightly-12-27-050b304 | `050b304` | 575,486 | `a64c58383195400b0cd4bf1b3db70a62067c56193531c969911c0ff1c52b3454` | built |
| nightly-12-25 | `0342a42` | 575,428 | `956eb098360e9b5119d1cf24d3e41f38991ef62a019594ed7909136b680fdc12` | built |
| nightly-12-24 | `ee172b7` | 575,427 | `f34612532aa957e20d73c2f52eb36035b007f6fdb46ef66d4c8e330613f08874` | built |
| stable-Week-Of-Dec-21 | `ee172b7` via Stable | 575,427 | `f34612532aa957e20d73c2f52eb36035b007f6fdb46ef66d4c8e330613f08874` | the 12-24 package, byte for byte |
| nightly-12-13 | `7ec3f5b` (26.3, mixins `e59da90`) | 425,079 | `c7139d67f7c48f5124298fbee36b41623e632fd82c450c4f81b876127798a6fa` | developer route (`INSTALL-26.3.md`) |
| nightly-11-22 | `f1bb66f` (26.3, mixins `e59da90`) | 386,082 | `2c2bee340b3e71f9fcccf195ce8341f24a8d3726531933cb61d8efec48cb8ade` | developer route (`INSTALL-26.3.md`) |

That the per-family forms reproduce the older builds is checked by the packages themselves: the 26.4.1 packages other than 12-31 came out byte for byte the same, in every file but the README, whether built from the sources as they were before the Dec 31 changes or from `native/` plus the overlay and the written forms, and the launcher builds were run on the former and on the 12-31 package as shipped. The table gives the packages as they stand after the Jan 1 refresh, whose README (in every package, the 26.3 ones included) is the only entry that changed in each of them, so every earlier launcher build still covers its package. On the Dec 31 SDK, `cargo test` passes 149 tests with three optional benchmarks ignored.

Launcher build fix (crate name, 2027-01-01): the first 0.1.1 packages renamed the Rust package to `FolaMaps`, expecting Cargo to normalise the library crate to `fola_maps`. It does not: the launcher compiles the crate as `--crate-name FolaMaps` (rustc warns that the name is not snake case), and it links a mod into the patched game only when the mod's crate name appears as an identifier in the patched source (`native_mods/patch.rs`, `named_mods`: only the mods a patch crate can refer to are its inputs). The injected code names `::fola_maps::…`, so the patched game was compiled without an extern for the mod and the Dec 28 build failed with 83 errors — 49 of them `cannot find fola_maps` / `unresolved import fola_maps`, the rest (`MapOverlay` not in scope, `Older`/`Newer`, unsized `str`, an ambiguous float `clamp`, an `Arc::downgrade` argument) fallout of types the mod crate provides. The package is `fola_maps` again, the name of the 0.1.0 packages and of upstream Kadir's Map (`trailgrid_maps`). The launcher's behaviour is by design and FolaMC, which only unpacks the `.hmod` and runs Horizon's `native-build`, needed no change.

Launcher build fix (setting kinds): with the crate found, five matches over the game's `NativeSettingValue` were no longer exhaustive: the Dec 27 builds added `Text` and `TextList` (the Mods list's text fields), and the matches listed the four kinds of the older builds (E0004 at `compat.rs` `map_option`, `setting_text` and `write_map_setting`, and `client.rs` `setting_value` and the settings click). The mod registers toggle, choice, range and colour settings only, and every one of these sites reads this mod's own rows, so each match now ends in a catch-all arm answering what the colour arm answers; naming the new variants would have broken the builds up to Dec 25, which do not have them.

Launcher build fix (Dec 29 to Dec 31): the Dec 29 build added `pack_only` to `hud::pictures::Picture`, which the mod fills in field by field for its map pages; the plain tree sets it to `false`, as the game's own resource pictures do, and `overlays/up-to-dec-28/` carries the former file for the builds up to Dec 28. The Dec 31 build (`b7fad5b`, "build the native mod SDK across source splits") split `game.rs` into files its build script mounts, and the function the `map-render-only` mixin targets is indexed at `horizon_client::game::game_render_frame::Game::render_frame` there; the manifest names that path, and the build script writes the former one for the builds up to Dec 30. The same build made `BlockRegistry` a shared value (`Clone`, no longer `Copy`) that `save::decode_with` and `encode_with` borrow; the two closures that outlive the game (the Xaero cache reader and the world-import scan) now own a clone of it, and the worker passes `&ctx.assets.registry`. The build script writes the former by-value forms for the older builds. With these, each of the three packages builds in the launcher.

Every package now has a source zip (`fola-maps-<game>-source-<build>.zip`, one per Horizon build; the Stable package shares the 12-24 one, the same game build). Each zip is the launcher's developer route for a build Horizon's releases list no longer pins: a `developer-<name>` version folder holding `developer.json` (`{"revision": "<the full commit>"}`), the official repository's content at that commit as a flat `git archive` tar, the repository's own `research-lock.json` at that commit, and `.installed`. `scripts/source_zips.py` builds them from the same table as the packages. Both routes were verified end to end on launcher 0.2.181 by unzipping the shipped zip into a launcher home's `versions/` and building the matching `.hmod` with `native-build --version developer-<name>`: the 12-24 zip (26.4.1, mixins `4b21053`) built in 107 s as `native-ee172b7-83b80b354990` and the 11-22 zip (26.3, mixins `e59da90`) in 76 s as `native-f1bb66f-a7497cb2423e`, both with nothing left out. INSTALL-SOURCE-ZIPS.md documents the route; the sizes and SHA-256 of the zips are in `dist/source-zips.json` at build time.

The 26.3 packages keep a static icon so the older 26.3 launcher can read them; the 26.4.1 packages use the APNG. In-game visual review on the Dec 27 to Dec 31 builds has not been done: the launcher builds above are the gate that was run.
## 0.1.0

Fola Maps is this fork's rebrand of Kadir's Map: new mod ID `fola_maps`, new display name, version restarted at 0.1.0. Five packages were built and validated, one per Horizon build:

- **nightly-12-25** (`0342a42`, Minecraft 26.4.1, Horizon Mixins `4b21053`), from this branch's tip (the 0.2.1 source set renamed to Fola Maps). `cargo horizon-mod check` fetched the signed `0342a42` SDK and compiled the crate against it; `cargo test` passed 149 tests with three optional benchmarks ignored; `cargo horizon-mod build` packed a package the package checker validated (format native-1/0342a42/4b21053). SHA-256 at validation: `998b985ef2023e1ed3b9ccad7f8b27d749f63a2da29c799856d1e0167fa13243`. Rebuilt after the launcher mixin fix and the 26.4.1 game-source fix below; the release asset was replaced with the rebuilt package.
- **nightly-12-24** (`ee172b7`, 26.4.1, `4b21053`), from the same source set with the pin moved by `cargo horizon-mod update --horizon ee172b7b26ebc080a62d0914363e5e3c4de68c84` (no breakage printed: the 0342a42 SDK-surface fix is additive for this mod). Check and package validation passed the same way (format native-1/ee172b7/4b21053). Rebuilt after the 26.4.1 game-source fix below; the release asset was replaced with the rebuilt package.
- **stable-Week-Of-Dec-21** (Stable channel, week of Dec 21): the launcher's Stable channel picks the newest dated Nightly of each Monday-to-Sunday week — for the week of Dec 21 that is the 2026-12-24 build `ee172b7` — so this channel is served by the 12-24 package under the Stable name. Format native-1/ee172b7/4b21053. Rebuilt after the 26.4.1 game-source fix below; the release asset was replaced with the rebuilt package.
- **nightly-12-13** (`7ec3f5b`, 26.3, `e59da90`), from the upstream 0.1.26 state (merge `c840937`) rebranded to Fola Maps 0.1.0 with its own pins kept. Check, build and package validation passed (format native-1/7ec3f5b/e59da90).
- **nightly-11-22** (`f1bb66f`, 26.3, `e59da90`), from the upstream 0.1.17 state (`b4a6e81`) rebranded to Fola Maps 0.1.0 with its own pins kept (nine modules, 19 mixins at that state). Check, build and package validation passed (format native-1/f1bb66f/e59da90).

WebAssembly: no wasm variant of Fola Maps exists. The mod's map, radar and camera work is built on ten `[[native.module]]` and up to 26 `[[native.mixin]]` rows per build (25 on 12-25 after the fix below), and a Horizon mod carries native code or WebAssembly, never both. The wasm edition added after 0.1.0 was removed in 0.1.1.

Launcher build fix (map-menu-icon): applying this mod's mixins against the pinned 12-25 build failed on the launcher with horizon-mixins `4b21053` error `E_UNSUPPORTED_MACRO` — "macro identity is ambiguous". The `map-menu-icon` mixin was an `AFTER_CALL` injection at the `rows.extend` selector inside `game::native_hooks::Game::list_native_mods`; on build `0342a42` that function's body carries a bare `format!` under an uncertain macro policy, and the mixins tool refuses to resolve such macros, so no selector-based mixin can target that function on that build. The fix removes the mixin from this pin's manifest: since `0342a42` the game itself fills the Mods-list icon from the package's bundled `icon.png` (`ModInfo::of(manifest, package.icon)`), which is the same byte array the helper injected, so the icon shown is unchanged. The 12-24/Stable, 12-13 and 11-22 packages keep the mixin — on those builds the game passes no package icon into `ModInfo::of`, so the mixin is what shows the icon, and their `list_native_mods` bodies carry no macro the tool must resolve, so the injection still applies.

Launcher build fix (26.4.1 game-source compile): with the mixin stage clear, the launcher's compile of the patched game source failed on the 26.4.1 pins with four errors — `E0609` no field `seed` on `SpawnInfo` (26.4 dropped the hashed biome seed from CommonPlayerSpawnInfo; the client now reads `game.remote.session.biome_seed()`, as the game's own `level_state.rs` does), two `E0609` no field `studio` on `Game` (the Studio editor left the game in 26.4.1, horizon #18628; the guards now use `game.replay.playing()`, which carries the same non-player-camera intent the studio freecam did), and `E0063` missing `model_data` in the terrain `Mesher` initializer (the 26.4.1 mesher takes the mod block-entity data per job; the mod's recorder passes the empty slice, the value the game computes when no mods contribute). The three 26.4.1 packages — nightly-12-25, nightly-12-24 and stable-Week-Of-Dec-21 — carry the fixed sources; the 26.3 packages (12-13, 11-22) build from the 0.1.26/0.1.17 upstream states that predate all three changes and are untouched. The 12-24/Stable packages keep their `map-menu-icon` mixin (that pin's `list_native_mods` has no ambiguous macro and the game there fills no package icon), so the icon still comes from the helper on those builds; their `horizon-mod.toml`, `Cargo.toml` and `Cargo.lock` keep their own `ee172b7` pin as shipped.

Launcher build fix (ChunkMembershipDelta::Returned): the next launcher compile failed with `E0004` non-exhaustive patterns — `ChunkMembershipDelta::Returned(_)` not covered, at the mod's chunk-key sync (client.rs 5238). 26.4.1 added the variant: a live column returned from a region transfer (`ChunkMap::take_back`), distinct from `Added`'s fresh load or generation; the enum is byte-identical at both 26.4.1 pins, so all three packages needed it. The match now covers it in the `Added` arm — `Added(pos) | Returned(pos)` — the same arm the game's own consumers use (`creaking.rs`, `ready_columns.rs`; only the tick scheduler keeps them apart, for saved-ticks bookkeeping the mod's key set does not do): a returned column is resident again, so `chunk_keys` gains it like a fresh arrival. An audit of every `match` in the injected sources then classified each scrutinee: the game enums matched without a wildcard are `ChunkMembershipDelta` (this fix), `Fluid` (all four variants covered), `NativeSettingValue` (all four covered) and `WaypointId` (both covered); `Clientbound`, `TintSource` and `WaypointTarget` carry wildcards; every other matched enum is mod-owned or std, which cannot drift against a pin. No other site remains. Rebuilt digests: nightly-12-25 `0d8b7e7f853352ffff58574fd5b8065606b67aef0a38c321c41821c55d69fc23`, nightly-12-24 and stable-Week-Of-Dec-21 `6518f119267270146c123196f2e01e3d4c04c58a97f3a2f00ba5a88ba9b96021` (same bytes: the Stable channel serves the 12-24 build under the Stable name). Each rebuilt asset was re-downloaded from the release and compared byte-for-byte with the local package before this note; the earlier digests above are superseded.

In-game visual review of the rebranded packages is pending the launcher's native build, as for 0.2.0/0.2.1.

Launcher build status (releases-list pinning, checked 2026-12-27): after the `Returned` fix, a rebuild of the **11-22** package passed every stage through the mod crate compile (41.8 s, no errors) and then failed at the patch stage with "`horizon@f1bb66f353cf…` is a source Horizon's releases list doesn't pin, so it isn't used until a list does." The launcher's native build resolves the mod's `[native] horizon` pin through the signed releases list (`dl.playhorizon.dev/dist/releases.json`, `objects["horizon@<full sha>"]`; launcher `native_mods.rs` `pinned_object`), and refuses a source the current list does not pin. The live list (issued 2026-12-26T18:11:45Z) pins exactly three game sources — `0342a42` (12-25), `ee172b7` (12-24) and `4d72ee1` (12-23), all 26.4.1 — plus two horizon-mixins revs (`4b21053`, `e59da90`). Neither `f1bb66f` (11-22) nor `7ec3f5b` (12-13) is pinned, so both 26.3 packages' patch stage is refused with the same message even though their tags (game, `sdk-<build>`) are still listed and the game itself installs. This is Horizon's pin rotation, not a defect in the packages: nothing to fix in the mod. Both assets stay as built and validated against their signed SDKs.

Build route for the 26.3 packages (verified against the launcher source, 2026-12-27): the launcher's developer install bypasses exactly this gate — `developer_install.rs` snapshots a clean checkout at its commit (`git rev-parse HEAD` + `git archive HEAD`) as `developer-source.tar`, and `native_mods.rs`'s source fetch takes that snapshot instead of the list pin ("a developer install's commit is in no releases list: its own snapshot is the source"; `DEVELOPER_PIN`, the branch at the `developer-source.tar` read). Everything the 26.3 packages need is still up: both builds' `sdk.json` (fetched from `dl.playhorizon.dev/nightly-…/sdk.json`) name Rust `1.99.1` and mixins rev `e59da90…`, which the current list still pins; only the `horizon@<commit>` object rotated. `BUILDING-26.3.md` in this repository gives the full per-build procedure for building the game yourself; the old-launcher route (a launcher from the Nov-22 era, which predates the list gate) is not viable: those launchers fetched the game from GitHub release addresses that now 404; the nightlies live on `dl.playhorizon.dev` only.

End-to-end sandbox verification of the no-build route (re-done on launcher 0.2.140, 2026-12-27): the launcher was run in a clean home against the release's provider folder in `versions/`, an instance with the release `.hmod` in `horizon-native-mods/` turned on in `horizon-mods.txt`, and `native-build --instance … --version developer-… --trust-native-code`. Re-running it on the zips as first shipped exposed two packaging defects the earlier 0.2.139 record did not catch: the 11-22 zip's `developer-source.tar` carried the GitHub-codeload layout (a `horizon-<commit>/` top folder) instead of the flat `git archive` layout the developer route unpacks — the launcher's source root (`api_gen` `crate_root` joins `root/crates/...` directly) would sit one level off — and both zips' `research-lock.json` was a stripped `{"minecraft":{"version":"26.3"}}` without `java_major`, which the launcher's prepare step refuses. Both zips were rebuilt (the tars are `git archive <commit>` of the official repository — content byte-identical to the official commits, `diff -r` clean against both — and `research-lock.json` is the repository's own committed file at each commit), the assets on the release were replaced, and the route was then verified end to end on 0.2.140: the 11-22 package built in 13 s and was selected as `native-f1bb66f-93651476cd12`, the 12-13 package in 14 s as `native-7ec3f5b-d12daa222565`, both with the stages in order (mod tools 246/260 MB, "Prebuilt game: only the mods compile (optimized)", Rust 1.99.1, "Compiling fola_maps (1 of 1)", "Applying the mixins", patch compile, "Installing the build") and `native-mods.json` reporting the developer base, the pinned horizon commit, mixins `e59da90`, `route: prebuilt`, `left_out: []`. The verification home used a placeholder resources folder to pass the prepared gate for the build check; the game's own prepared data comes from the user's installed nightly (INSTALL-26.3.md step 3). Rebuilt zip digests: `fola-maps-26.3-source-11-22.zip` `06ff4ea1818ab07eee0b027a76b631ca548750b8110978a0e7b01d176ab684bc`, `fola-maps-26.3-source-12-13.zip` `bbbd3143186ce295045eb6540b2400deb1a23ab83995e48c5bd3b8e10625556c`.

## 0.2.1

- The waypoint ring animation now also fires when a waypoint is created, imported from a clipboard link, or received through chat: `save_name` and both `merge_waypoints` import sites set `waypoint_pulse`, which the existing `draw_waypoint_pulse` renderer draws on the open map. The map's opening fade animation is on by default (`map_open_animation`).
- `cargo horizon-mod check` passed on the `0342a42` SDK with the changed sources, and the serial Rust suite passed 149 tests, with three optional benchmarks ignored. `rustfmt`'s parser accepted the rewritten `src/client.rs` module source.
- Visual review of the new pulse on a live Nightly instance is pending the launcher's native build, as for 0.2.0.

## 0.2.0

- The mod pin moved to **Horizon Nightly 2026-12-25 (`0342a42`)**, Minecraft **26.4.1**, with Horizon Mixins `4b21053`. The exact-build SDK for `0342a42` was fetched and verified by `cargo horizon-mod check`.
- `cargo horizon-mod check` passed for the whole native project on the Nightly: the ten `[[native.module]]` file paths and all `[[native.mixin]]` targets resolve on `0342a42`, and `cargo check` completed against the pinned SDK's `horizon-mod-api`.
- The serial Rust suite passed 149 tests, with three optional benchmarks ignored, against the `0342a42` SDK. The crate needed no source change across the `c666da0` to `0342a42` surface delta either; the 75-item Nightly surface change is additive for everything this mod calls.
- The 26.3 to 26.4.1 game-version jump is covered by the exact-build pin and the launcher's native build; in-game checks on a 26.4.1 Nightly instance were not repeated for this entry.

## 0.1.28

- The mod pin moved from Nightly 2026-12-13 (`7ec3f5b`) to the Horizon **Latest** channel build 2026-12-19 (`c666da0`), Minecraft 26.3, with Horizon Mixins `4b21053`. The exact-build SDK for `c666da0` was fetched and verified by `cargo horizon-mod check`.
- `cargo horizon-mod check` passed for the whole native project: the manifest's ten `[[native.module]]` file paths and all `[[native.mixin]]` targets resolve on the pinned build, and `cargo check` completed against the pinned SDK's `horizon-mod-api`.
- The serial Rust suite passed 149 tests, with three optional benchmarks ignored, against the `c666da0` SDK. No source change was needed for the crate: every surface change between `7ec3f5b` and `c666da0` that this mod touches is additive for a native build.
- In-game checks on the Latest channel were not repeated for this entry; the 0.1.26 in-game results apply until the launcher's native build is exercised on an instance pinned to `c666da0`.

## 0.1.26

- Horizon Nightly 2026-11-22 (`f1bb66f`) selected `native-f1bb66f-0d36ac8103f5` in the test profile. All 66 archive entries matched the source files.
- The serial Rust suite passed 149 tests, with three optional benchmarks ignored. A separate test of the map layout checked seven widths from 320 to 2560 pixels for local and multiplayer controls, with both sidebar types open and with the sidebar closed.
- The updated map opened in the local test world. Horizon reported an occluded window when asked to capture the frame. Visual review of the updated controls is pending.
- The main Horizon profile selected `native-f1bb66f-73e56e0e97e9`. The installed archive matched the release package. Freecam+ and all ten existing map data files retained their SHA-256 hashes.

## 0.1.25

- Horizon Nightly 2026-11-22 (`f1bb66f`) selected `native-f1bb66f-0c0c1c3f9dd9` in the test profile. The archive passed its integrity check and the serial Rust suite passed 149 tests, with three optional benchmarks ignored.
- In `Kadir-025-QA`, right-clicking Last Death enabled tracking. Turning 180 degrees reversed the arrow while the distance and elevation stayed at 24 m and +5. A second right-click hid the arrow. Reaching the marked position showed the arrival message and then cleared it.
- The recent death marker offered Replay item scatter. Selecting it after the initial effect had ended displayed the dropped diamond and apple icons again. The replay cleared after its animation.
- The main Horizon profile selected `native-f1bb66f-c49f47a79aaf` with Freecam+. The installed map archive matched the release package, and all ten existing map data files and the Freecam+ package retained their SHA-256 hashes.

## 0.1.24

- Horizon Nightly 2026-11-22 (`f1bb66f`) built and selected `native-f1bb66f-7aaf7ad15ed8` in the test profile. All 66 packaged files matched the source tree.
- The serial Rust suite passed 148 tests with three optional benchmarks ignored. The new test covers both red phases, the expiration time and reduced motion.
- In the isolated `Kadir-024-QA` world, the in-world and minimap death markers alternated between the two red colors. The world map showed the red skull with the dropped diamond and apple icons at close zoom. The icons disappeared after the effect expired.

## 0.1.23

- Horizon Nightly 2026-11-22 (`f1bb66f`) built and selected `native-f1bb66f-1010ed36b701` in the test profile. The 0.1.23 source package matched all 66 packaged files and its SHA-256 checksum.
- A local smoke test opened the saved waypoint at X -72, Z -80 with native block models while the player was at X 1200, Z 0. The final build stayed in Saved 3D while rotating with the chunk grid enabled. A screenshot showed the projected grid following the slope.
- The serial Rust suite passed 147 tests, with three optional benchmarks ignored. One parallel run failed two existing asynchronous atlas-identity assertions while Horizon was active. The new tests cover near-plane clipping, relief projection and retention of foreign claims in a later survey.
- The claim layer changes were tested against fixtures. A live Horizon SMP claim survey was outside this check.

## 0.1.22

- Horizon Nightly 2026-11-22 (`f1bb66f`) built and selected `native-f1bb66f-d1a26e84131f` in the test profile.
- The Rust suite passed 146 tests, with three optional benchmarks skipped. The orbit coverage test verifies chunk selection before and after rotation across negative coordinates.
- In the local test world, the cube opened Horizon's world renderer with visible block geometry. Rotating a wide view retained native 3D. Zooming past the loaded area showed the 2D status, and zooming in restored native 3D.
- The main Horizon profile updated from 0.1.17 and selected `native-f1bb66f-b4696acc6bbb` with Freecam+ 2.0.5. The Freecam+ package and all seven map data files matched their SHA-256 hashes from before the update.

## 0.1.21

- The Horizon Nightly 2026-11-22 SDK (`f1bb66f`) built and selected `native-f1bb66f-47b0242b42d9` in the test profile.
- The Rust suite passed 145 tests. Three optional benchmarks were ignored. The new PNG test checks block boundaries, negative chunk coordinates, transparent gaps, and single-image export when region splitting is enabled.

- In the isolated `Kadir-021-QA` creative world, the two-corner export wrote a PNG, the 2D exploration overlay tinted uncovered space, and the save scan showed its progress and reported 204 imported chunks. Xaero's review dialog opened with its source profile and Apply and Cancel controls. The waypoint sidebar opened and selecting the test marker moved the view and displayed its ring.

## 0.1.18

- The signed SDK for Horizon Nightly 2026-11-22 (`f1bb66f`) built the mod. The native package checker passed.
- The standalone Rust suite passed 144 tests. Three optional benchmarks were ignored. The new regression test checked lookahead reads across negative coordinates and confirmed that the nearby cache stays separate from distant terrain.
- The offscreen comparison used the same world seed, starting position, 1920 × 1080 resolution and a separate 761 MB cache copy for each version. Across the three movement intervals, the median interval p95 for CPU map drawing went from 3.676 ms to 2.975 ms. The highest interval p95 went from 4.747 ms to 3.962 ms.
- A local-world smoke test covered rotation, pitch, the right-click menu, returning to 2D and keeping a waypoint. On Horizon SMP the surface map and waypoint list opened successfully, and the main profile's map data hashes stayed the same. The foreign-claim switch persisted, but the test view did not provide a measurable foreign overlay.

## 0.1.16

The checked source package built with Freecam+ on Horizon Nightly 2026-11-22 (`f1bb66f`). In a disposable world with sandstone, brick, and plank surfaces, close zoom displayed texture details inside individual blocks and the 3D panel showed the structures at different elevations. Both settings changed what the screen displayed, and the existing waypoint still opened the correct area.

After restarting the client with the player more than 600 blocks away, opening the same waypoint displayed the stone tower in the 3D panel from cached heights. Horizon SMP opened the map and waypoint list with a copy of the existing cache. The original map files matched their pre-test hashes.

## 0.1.15

Horizon Nightly 2026-11-22 (`f1bb66f`, 21:01 UTC) built Kadir's Map and Freecam+ together. The radar calls the Nightly's mob layer renderer with the engine's resolved armor layers.

The test build opened a copy of `New World` with the map enabled and passed the Freecam movement check. On Horizon SMP, the waypoint list opened and the claims toggle displayed and hid a nearby claim. The live test retained the existing cache paths and waypoint records in the copy, and the original map data matched its pre-test hashes.

## 0.1.14

The source package passed the native package checker and built alongside Freecam+ on Horizon Nightly 2026-11-22 (`2b77287`). On the pinned SDK, 142 tests passed and three were ignored. The claim tests cover a successful claim and unclaim, a rejected request, and a complete 11 × 11 survey at negative coordinates.

On live Horizon SMP, the toolbar switch showed an amber overlay for a nearby claim and hid it on a second click. Automatic survey lines stayed out of chat. The client opened the map and waypoint list with a copy of the existing cache, and the source map data retained its hashes. The live check only read claim data.

## 0.1.13

The source `.hmod` passed the native package checker and built on macOS Apple Silicon for Horizon Nightly 2026-11-22 (`2b77287`), Minecraft 26.3 and Mixins `e59da90`.

In a local world, Ctrl+F found a setting from a different tab by its English and Russian names. The setting could be changed from the results. At GUI scale 2, the waypoint Share menu opened a link in the chat input, and Escape closed the menu before closing the waypoint list. The first Delete click kept the waypoint and asked for confirmation.

On Horizon SMP, the world map and waypoint list opened with a copy of the existing profile. The copy retained the original waypoint records and cache paths. All map files in the original profile kept their SHA-256 hashes during the check.

## 0.1.12

The native package passed the registry checker and built as `native-2b77287-29b6adc81ee6` on Minecraft 26.3 and Horizon Nightly 2026-11-22. The test instance uses the same package as the prepared download.

The redesigned screens were exercised at 960 × 640 GUI units in English and 480 × 320 in Russian. The in-game checks covered waypoint search and selection, the map sidebar and context menu, PNG export, changing and dragging settings, radar categories, minimap placement, and returning from the cache screen. The first click on a waypoint's delete button left the saved waypoint in place and exposed confirmation.

On Horizon SMP, the final build opened the map and waypoint list on a copy of the existing profile. All prior waypoint records and cache paths were present. The main profile's map files kept their pre-test hashes.

## 0.1.11

The package passed the registry checker and built as `native-2b77287-6bc316a5b65f` on macOS Apple Silicon against Horizon Nightly 2026-11-22 (`2b77287`), Minecraft 26.3 and Mixins `e59da90`. On the exact SDK, 140 tests passed and three were ignored.

In a disposable save, typing replaced the default waypoint name, Tab switched between the name and group fields, and F2 changed the selected waypoint without losing its group. The client command `/mapdeaths` printed local history.

A new Overworld with far terrain enabled wrote 563 far-terrain records into the map cache using the Nov 22 surface API. A separate save scan added a distant region to the export and left its source region file byte for byte unchanged.

The final package ran on Horizon SMP with a copy of the existing map. The live server opened the map and waypoint list and displayed textured radar icons. The original cache paths and waypoint records were present. The main map data matched its pre-test hashes.

## 0.1.10

The package passed the Horizon registry checker and built with Freecam+ 2.0.5 on Horizon Nightly `8f83e5c`, Minecraft 26.3. The final native build is `native-8f83e5c-6995a5ecf9ad`. On the pinned SDK, 140 tests passed and three were ignored.

In disposable worlds, the UI was exercised in English at 1920 × 1280 GUI units and in Russian at 480 × 320. The tests created a waypoint, searched for it with the keyboard, opened the map and sidebar context menu, centered on a waypoint, exported PNG terrain, changed a setting in both directions, dragged a settings slider, opened radar categories and minimap placement, and returned to the game from the waypoint list. A separate local regression check confirmed that the save scan still exports distant terrain and leaves the original region file unchanged.

The final build opened the world map and waypoint list on live Horizon SMP using an isolated copy of the existing profile. All prior cache paths and waypoint records were present. The main launcher profile now selects the tested native build. All five original map data files and the Freecam+ package matched their pre-install hashes.

## 0.1.9

The package passed the Horizon registry checker. Horizon Nightly `8f83e5c` built it with Freecam+ 2.0.5 on Minecraft 26.3 as `native-8f83e5c-aad034f744cf`. On the pinned SDK, 140 tests passed and three were ignored.

In a local save, the scan added a region at block coordinates (8192, -4096) that the client had never visited. The region appeared in a 512 × 512 PNG export after the scan and its source file retained its original SHA-256 hash. The merge test verifies that known colors and heights survive a scan while gaps and a separate dimension can be added. The local radar displayed textured 3D sheep, villager, and iron golem icons.

On Horizon SMP, the radar rendered textured 3D mobs and both the world map and waypoint list opened. The isolated test profile found every original waypoint record and cache path. The server save was outside this check. The main launcher profile now selects the tested native build. The five existing map data files and the Freecam+ package matched their pre-install SHA-256 hashes.

## 0.1.8

The package passed the Horizon registry checker and ran with Freecam+ 2.0.5 on Minecraft 26.3 and Horizon Nightly `8f83e5c`. The final native build was `native-8f83e5c-262722ca4d25`. On the pinned SDK, 139 tests passed and three were ignored.

The LAN run exported one PNG from the world map, then imported a copied Xaero `world-map/client.cfg` and the client's selected profile. The game applied the PNG preferences, disabled waypoint visibility and separate world map cave height. The second export wrote four 512 × 512 region PNGs. The export regression test covers night tint, claim colors, negative region coordinates and cleanup after a failed split export.

The final build opened the world map and waypoint list on Horizon SMP with a copy of the existing data. The existing map cache paths and all original waypoint records remained present. The update to the main profile preserved all five map data files byte-for-byte and verified the Freecam+ package hash.

## 0.1.7

Horizon Nightly `8f83e5c` built Kadir's Map 0.1.7 and Freecam+ 2.0.5 together as `native-8f83e5c-11b3350a9ce5`. The native package checker passed. On the pinned SDK, 137 tests passed and three were ignored.

On Horizon SMP, the new version received the Overworld signal and opened the map and waypoint list on a copy of the main profile. The copied cache paths and all original waypoint records were present. In a second live login, the server's signal switched from a different map selected in the copy to the existing Default map. The server reported no public warps during the check.

The LAN test used two Overworlds with distinct hashed seeds at the same address, kept normal Nether travel in the first world map, automatically chose a separate map for the second Overworld, and restored the first world on a later connection. It verified separate terrain files and waypoints and retained the fixture from the previous version.

The main launcher profile selected the tested build. All five map data files matched their backed-up copies by SHA-256. The Freecam+ package also matched its pre-install hash.

## 0.1.6

Horizon Nightly `8f83e5c` built Kadir's Map 0.1.6 and Freecam+ 2.0.5 together as `native-8f83e5c-525cab6e55b6`. The native package checker passed. On the pinned SDK, 136 tests passed and three were ignored.

The two-client LAN test created a marker in the default server cache, created and selected a named world from the map, and saved a waypoint to the named world. The client reopened in the same named world after a restart. Returning to Default restored the original waypoint scope, and both terrain caches remained present. The regression test also covers separate waypoint groups and death markers.

The main profile selected the checked build. All five existing map data files and the installed Freecam+ package matched their pre-install hashes. Host verification used a local server. Live Horizon SMP and automatic server subworld discovery were outside these checks.

## 0.1.5

The map and Freecam+ 2.0.5 built together on macOS Apple Silicon against Minecraft 26.3 and Horizon Nightly `8f83e5c`. The launcher selected `native-8f83e5c-97a8213514ed` without omitting either mod.

Both release archives passed the native package checker. The test profile opened the existing world and loaded the map. The camera changed its view while the player stood still, and the second U press restored the normal view. All four existing camera runtime tests passed.

The main profile reached the title screen after installation. Options → Mods displayed **Kadir's Map** with the new pixel-art icon and **Freecam+ 2.0.5** with its Russian display name and icon. All files in the original map data directory matched their pre-install hashes. The mod ID remains `fola_maps`.

Multiplayer was outside these checks.
