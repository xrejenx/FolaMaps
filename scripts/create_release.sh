#!/usr/bin/env bash
# Create the v0.1.1 pre-release on GitHub and upload all 8 .hmod assets.
# Auth: GITHUB_TOKEN env var (PAT), never hardcoded.
set -euo pipefail
: "${GITHUB_TOKEN:?Set GITHUB_TOKEN to the PAT first}"
PAT=$GITHUB_TOKEN
REPO=xrejenx/FolaMaps
API=https://api.github.com/repos/$REPO
UP=https://uploads.github.com/repos/$REPO/releases
DL=/home/z/my-project/download
COMMIT=$(git -C /home/z/my-project rev-parse HEAD | cut -c1-7)

echo "== sha256 of every asset =="
cd "$DL"
sha256sum FolaMaps-0.1.1-*.hmod FolaMaps-Wasm-0.1.1-*.hmod | tee /tmp/sha256.txt

echo "== build release notes =="
cat > /tmp/release-notes.md <<EOF
Fola Maps 0.1.1 — the sandboxed WebAssembly edition, built for **every Horizon build the mod ships for** (11-22 through 12-25 nightly + stable).

## Native packages (26.4.1)

| asset | for |
|---|---|
| FolaMaps-0.1.1-nightly-12-25-26.hmod | 12-25 nightly |
| FolaMaps-0.1.1-nightly-12-24-26.hmod | 12-24 nightly |
| FolaMaps-0.1.1-stable-Week-Of-Dec-21.hmod | stable (week of Dec 21) |

## WebAssembly packages (sandboxed, no native code)

| asset | for | markers on engine map |
|---|---|---|
| FolaMaps-Wasm-0.1.1-nightly-12-25-26.hmod | 12-25 nightly | yes (minimap_markers) |
| FolaMaps-Wasm-0.1.1-nightly-12-24-26.hmod | 12-24 nightly | no (hook first ships in 0342a42) |
| FolaMaps-Wasm-0.1.1-stable-Week-Of-Dec-21.hmod | stable (week of Dec 21) | no (same build as 12-24) |
| FolaMaps-Wasm-0.1.1-nightly-12-13-26.hmod | 12-13 nightly (26.3) | no (pre-26.4 surface) |
| FolaMaps-Wasm-0.1.1-nightly-11-22-26.hmod | 11-22 nightly (26.3) | no (pre-26.4 surface) |

## Install

1. Download the pair for your game build: one **native** FolaMaps .hmod and one **FolaMaps-Wasm** .hmod.
2. Horizon launcher → Mods → Add, pick both files, restart.

The wasm edition renders the engine minimap and adds \`/fola\` commands, share links, waypoint settings and keybindings; the native edition stays the full map renderer. Both are quiet when the other one is running (the wasm edition steps aside when it sees \`folamaps\` loaded).

## Feature coverage by build

- **12-25 (0342a42)**: everything, including session waypoints drawn as engine-map markers (\`minimap_markers\`) and rebinding-aware keys (\`key_mapping_matches\`).
- **12-24 + stable (ee172b7)**: same code, \`minimap-markers\` feature off — the hook does not exist in that SDK; waypoints stay reachable through \`/fola\` list, share links and the chat Add action.
- **26.3 pair (7ec3f5b, f1bb66f)**: \`sdk-26-3\` feature — key handling compares through \`mod_key\`; 11-22 also uses \`Host::on("folamaps")\` for the native-companion check (\`loaded_mod_ids\` is newer).

## Verify

\`\`\`
$(cat /tmp/sha256.txt)
\`\`\`

Every package passed \`cargo horizon-mod check\` (registry check): \`folamaps_wasm 0.1.1 (mod, API 0.2, client)\` and \`FolaMaps 0.1.1\`. Details, including how the wasm binaries were produced in a memory-constrained sandbox (documented env knobs, truthful \`horizon.build\` identity), are in native/VALIDATION.md.
EOF
wc -l /tmp/release-notes.md

echo "== create release =="
python3 - <<'EOF'
import json, urllib.request

pat = __import__("os").environ["GITHUB_TOKEN"]
import subprocess
commit = subprocess.check_output(
    ["git", "-C", "/home/z/my-project", "rev-parse", "HEAD"], text=True).strip()
body = open('/tmp/release-notes.md').read()
data = json.dumps({
    "tag_name": "v0.1.1",
    "target_commitish": commit,
    "name": "Fola Maps 0.1.1 — wasm for every build",
    "body": body,
    "draft": False,
    "prerelease": True,
}).encode()

req = urllib.request.Request(
    "https://api.github.com/repos/xrejenx/FolaMaps/releases",
    data=data,
    headers={"Authorization": f"token {pat}", "Accept": "application/vnd.github+json",
             "Content-Type": "application/json"},
    method="POST",
)
try:
    with urllib.request.urlopen(req) as r:
        out = json.load(r)
        print("release id:", out["id"], "| tag:", out["tag_name"], "| html:", out["html_url"])
        open('/tmp/release_id', 'w').write(str(out["id"]))
except urllib.error.HTTPError as e:
    print("HTTP", e.code, e.read().decode()[:400])
    raise SystemExit(1)
EOF

RELEASE_ID=$(cat /tmp/release_id)
echo "== upload assets (release $RELEASE_ID) =="
for f in FolaMaps-0.1.1-nightly-12-25-26.hmod FolaMaps-0.1.1-nightly-12-24-26.hmod \
         FolaMaps-0.1.1-stable-Week-Of-Dec-21.hmod FolaMaps-Wasm-0.1.1-nightly-12-25-26.hmod \
         FolaMaps-Wasm-0.1.1-nightly-12-24-26.hmod FolaMaps-Wasm-0.1.1-stable-Week-Of-Dec-21.hmod \
         FolaMaps-Wasm-0.1.1-nightly-12-13-26.hmod FolaMaps-Wasm-0.1.1-nightly-11-22-26.hmod; do
  code=$(curl -s -o /tmp/up.json -w "%{http_code}" \
    -H "Authorization: token $PAT" -H "Content-Type: application/octet-stream" \
    --data-binary @"$DL/$f" \
    "$UP/$RELEASE_ID/assets?name=$f")
  state=$(python3 -c "import json;print(json.load(open('/tmp/up.json')).get('state','?'), json.load(open('/tmp/up.json')).get('size','?'))" 2>/dev/null || head -c 200 /tmp/up.json)
  echo "$f -> HTTP $code ($state)"
done
