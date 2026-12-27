# Building the 26.3 packages (nightly-11-22 and nightly-12-13) today

Horizon's current signed releases list pins only the 26.4.1 game sources, so the
launcher refuses the patch stage for the two 26.3 packages with "`<build>` is a
source Horizon's releases list doesn't pin". The launcher's own escape hatch for
exactly this case is a **developer install**: a local checkout of the game at
the pinned commit becomes the game base, and its committed source snapshot
replaces the list-pinned source. The launcher source says it outright
(`launcher/src/developer_install.rs`): "no releases list pins a developer
commit, so a native build's mixins read this", and `native_mods.rs`:
"a developer install's commit is in no releases list: its own snapshot is the
source".

Everything needed is still available: both builds' game files and SDK indexes
are still listed on `dl.playhorizon.dev` (the tags `nightly-2026-11-22-f1bb66f`
and `nightly-2026-12-13-7ec3f5b` are in the current list's tags), the mixins
tool rev both packages pin (`horizon-mixins@e59da90…`) is **still pinned by the
current list**, and both builds' `sdk.json` name Rust `1.99.1` — the toolchain a
current launcher already fetches. Only the `horizon@<commit>` source object
rotated away; the developer install supplies that one object yourself.

These instructions build the game from the official repository at the exact
official commit, using the launcher's documented developer-install flow. Build
time for the game is the long pole: expect the same order as your 11-22 log
(the prebuilt check alone was ~214 s there; a full game build is tens of
minutes).

## What you need

- The Horizon launcher (current is fine — 0.2.139 today; the developer route
  is part of it, `horizon-launcher developer-install …`).
- Rust 1.99.1 with the same target the SDK names (`sdk.json`
  `toolchain.rust` is `1.99.1` for both builds). The launcher's own managed
  toolchain at `~/.local/share/horizon-launcher/rust/1.99.1-…` works if you add
  its `bin` to `PATH` for the game build.
- Git, and roughly 2 GB free for the checkout plus build target directory.
- The `.hmod` you want to build: `FolaMaps-0.1.0-nightly-11-22-26.hmod` or
  `FolaMaps-0.1.0-nightly-12-13-26.hmod` from the 0.1.0 release.

## Per-build constants

| | nightly-11-22 | nightly-12-13 |
|---|---|---|
| Horizon commit | `f1bb66f353cf67f2aa4665293fc75c8d91186fc7` | `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` |
| Minecraft | 26.3 | 26.3 |
| Rust toolchain | 1.99.1 | 1.99.1 |
| Mixins rev | `e59da90…` (still pinned) | `e59da90…` (still pinned) |

## Steps

Run these from scratch, once per build. Replace `<COMMIT>` with the commit from
the table (the full 40 hex digits, exactly as the package's
`horizon-mod.toml` `[native] horizon` pins it).

1. **Checkout at the exact commit.** The checkout must end clean and exactly
   at the commit, because the launcher snapshots it with
   `git rev-parse HEAD` + `git archive HEAD` and refuses a dirty tracked tree
   ("The developer checkout has dirty tracked inputs").

   ```bash
   git clone https://github.com/horizon-rust/horizon.git horizon-263
   cd horizon-263
   git checkout <COMMIT>
   ```

2. **Build the game and companions** (the launcher's own message names these
   exact packages):

   ```bash
   cargo build -p horizon-game -p horizon-prepare -p horizon-server
   cargo build -p horizon-ctl --bin horizon-ctl
   ```

   The resulting binaries land in `target/debug/` (`target/release/` with
   `--release`; either works — pass that directory's `horizon-client` as
   `--program`).

3. **Generate the wasm standard library** beside the game program (the
   launcher looks for `horizon-wasm-std.wasm` next to `--program`):

   ```bash
   cargo run --locked -p cargo-horizon-mod -- wasm-std target/debug/horizon-wasm-std.wasm
   ```

4. **Compile the exporters into the checkout**:

   ```bash
   cargo run --locked -p horizon-prepare -- compile-exporters --root .
   ```

   This fills the checkout's `exporters/` folder; the install checks
   `exporters/manifest.json` exists and matches the sources.

5. **Install the developer build** (the launcher runs the checkout's packager
   via `cargo run -p xtask -- package`, snapshots the committed source as
   `developer-source.tar`, and records `developer.json` with the revision):

   ```bash
   horizon-launcher developer-install . \
     --program target/debug/horizon-client --trust-unsigned
   ```

   You must pass `--trust-unsigned`: the build runs the checkout's build code
   and an unsigned game with your rights. The command prints the installed
   base's tag (`developer-<hash>`).

6. **Make an instance on that base** and point it at your checkout's exporters
   if asked. In the launcher UI pick the new `developer-…` base explicitly
   (developer bases are never selected automatically — the CLI help says
   "developer base is allowed only when explicitly selected or named with
   --version").

7. **Install the mod package.** Put the `.hmod` at
   `horizon-native-mods/folamaps.hmod` inside the instance directory (the
   mod ID of this fork is `folamaps` from 0.1.1; the 0.1.0 packages used `fola_maps`), enable Fola Map for the instance, and
   allow native code for the install when prompted.

8. **Build native mods for the instance** — the same button you used for the
   11-22 attempt. Expected stages this time: the prebuilt check, the Rust
   toolchain check (1.99.1 — already present), the mod crate compile
   (`Compiling fola_maps`, the 41.8 s step that already passed), then the
   patch stage, which now reads the developer source snapshot instead of the
   list — no more "releases list doesn't pin" refusal — followed by the
   patched-source compile and the function-replacement compile.

The mod pins match by construction: `[native] horizon` in the package's
manifest is the same commit you checked out, `[native] mixins` is `e59da90…`,
which the current list still pins, and the SDK the tool fetches
(`sdk-f1bb66f…` / `sdk-7ec3f5b…`) is still listed. The launcher's
`mismatch` check compares each mod's pin against the build's own revision —
here both sides are the same commit, so nothing mismatches.

## Notes

- The two builds want two checkouts (or one checkout, re-checked-out and
  rebuilt, twice). The `developer-<hash>` bases are separate installed bases;
  you can keep both and switch instances between them.
- A developer base never updates itself ("Select this base explicitly;
  automatic updates never replace it"), so the instance stays on 26.3.
- The game binary you build is unsigned; the launcher says so on the base's
  label ("Local unsigned developer build"). That is inherent to the route.
- If the exporters check fails ("The packaged exporters are missing, changed
  or do not match the checkout sources"), re-run step 4 and retry step 5 —
  the message itself says "Recompile the exporters before installing".
- If the packager fails, the message is "The checkout's release packager
  failed; no developer build was installed." — the fix is always the same:
  make sure the tree is clean and exactly at the commit, rebuild, retry.
