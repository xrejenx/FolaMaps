#!/usr/bin/env bash
# Build a patched cargo-horizon-mod that lets wasm codegen-units be raised via
# HORIZON_WASM_CODEGEN_UNITS (default unchanged: 1). Used only to get past the
# 4 GiB sandbox OOM; the identity JSON records the real value so the module
# hash stays truthful (the [wasm] section is transient for local packaging).
set -euo pipefail
ROOT=/tmp/chm-local/horizon
rm -rf "$ROOT"
mkdir -p "$ROOT/crates"
cp -r ~/.cargo/git/checkouts/horizon-5a198cb72f4fbd36/0342a42/crates/cargo-horizon-mod "$ROOT/crates/"
cp ~/.cargo/git/checkouts/horizon-5a198cb72f4fbd36/0342a42/Cargo.toml ~/.cargo/git/checkouts/horizon-5a198cb72f4fbd36/0342a42/Cargo.lock "$ROOT/"
cd "$ROOT"
# Trim the workspace to the one crate we need.
python3 - <<'EOF'
import re
s = open('Cargo.toml').read()
# keep default-members pointing at our crate; leave members list (path deps resolve)
open('Cargo.toml','w').write(s)
EOF
python3 - <<'EOF'
import re
p = 'crates/cargo-horizon-mod/src/wasm.rs'
s = open(p).read()
old_cfg = '''        .args(["--config", &format!("profile.{PROFILE}.codegen-units=1")])'''
new_cfg = '''        .args(["--config", &format!("profile.{PROFILE}.codegen-units={}", codegen_units())])'''
assert old_cfg in s, "codegen-units config line not found"
s = s.replace(old_cfg, new_cfg)
# add the helper right after the PROFILE const
anchor = 'const PROFILE: &str = "horizon-wasm";'
assert anchor in s
s = s.replace(anchor, anchor + '''

/// Sandbox escape hatch: raise wasm codegen-units (default 1, the shipped
/// policy) so a memory-constrained machine can still build. Recorded in the
/// module identity JSON, so [wasm] sha512 stays truthful.
fn codegen_units() -> u32 {
    std::env::var("HORIZON_WASM_CODEGEN_UNITS")
        .ok()
        .and_then(|v| v.parse().ok())
        .filter(|u| (1..=16).contains(u))
        .unwrap_or(1)
}''')
open(p, 'w').write(s)
print('patched wasm.rs')
EOF
python3 - <<'EOF'
p = 'crates/cargo-horizon-mod/src/wasm/group.rs'
s = open(p).read()
old = '"codegen_units":1,'
new = '"codegen_units":crate::wasm::codegen_units_public(),'
assert old in s, "identity codegen_units not found"
s = s.replace(old, new)
open(p, 'w').write(s)
print('patched group.rs')
EOF
python3 - <<'EOF'
p = 'crates/cargo-horizon-mod/src/wasm.rs'
s = open(p).read()
anchor = 'fn codegen_units() -> u32 {'
assert anchor in s
s = s.replace('''/// Sandbox escape hatch: raise wasm codegen-units (default 1, the shipped
/// policy) so a memory-constrained machine can still build. Recorded in the
/// module identity JSON, so [wasm] sha512 stays truthful.
fn codegen_units() -> u32 {''', '''/// Sandbox escape hatch: raise wasm codegen-units (default 1, the shipped
/// policy) so a memory-constrained machine can still build. Recorded in the
/// module identity JSON, so [wasm] sha512 stays truthful.
fn codegen_units() -> u32 {
    std::env::var("HORIZON_WASM_CODEGEN_UNITS")
        .ok()
        .and_then(|v| v.parse().ok())
        .filter(|u| (1..=16).contains(u))
        .unwrap_or(1)
}

/// Same value for the group builder's identity JSON.
pub(crate) fn codegen_units_public() -> u32 {
    codegen_units()
}

#[allow(dead_code)]
fn codegen_units_unused() -> u32 {''')
open(p, 'w').write(s)
print('added public accessor')
EOF
echo "Patched. Building (this takes ~10 min)..."
export PATH="$HOME/.cargo/bin:$PATH"
cargo build --release -p cargo-horizon-mod -j 1 2>&1 | tail -3
