# Source overlays for older Horizon builds

`native/` follows the newest Horizon builds. A game change that cannot be written once for
every build (a struct the mod fills in field by field, a variant an older game lacks) is kept
here instead: one folder per family of builds (the folders hold only files that
replace project files, so this description stays outside them), holding the files that differ, at their paths
under `native/`. `scripts/build_packages.py` copies a folder over the project for the builds
that need it, as the table there says.

- `up-to-dec-28/`: the builds up to Dec 28 (`a397cae`, `0ee5716`, `32847fd`, `050b304`,
 `0342a42`, `ee172b7`). `src/map_pictures.rs` builds a `Picture` without `pack_only`.
