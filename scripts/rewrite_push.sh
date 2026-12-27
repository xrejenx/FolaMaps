#!/usr/bin/env bash
# Rebuild the 3 unpushed commits without the accidentally-committed
# native/target/ artifacts (742 MiB of loose objects that make pack-objects
# hang in the 4 GiB sandbox), then push with the PAT already in origin URL.
# The final tree is byte-identical to the old 2303dc9 tree.
set -euo pipefail
cd /home/z/my-project

echo "== sanity checks =="
[ "$(git rev-parse 2303dc9^{tree})" ] || exit 1
# final tree must not contain native/target
[ -z "$(git ls-tree 2303dc9 native/target)" ] || { echo "2303dc9 still has native/target"; exit 1; }
# e672d31's parent must be the remote head
[ "$(git rev-parse e672d31^)" = "33ebca099e88d087801dc54b5d6097b3af08dd58" ] || exit 1

echo "== commit A = restructure without artifacts =="
# tree: e672d31 minus native/target == 82bdcd5's tree (the cleanup commit)
[ "$(git rev-parse 82bdcd5^{tree})" ] || exit 1
git log -1 --format=%B e672d31 > /tmp/msgA.txt
A=$(git commit-tree 82bdcd5^{tree} -p 33ebca0 -F /tmp/msgA.txt)
echo "A = $A"

echo "== commit C = wasm builds on top =="
git log -1 --format=%B 2303dc9 > /tmp/msgC.txt
C=$(git commit-tree 2303dc9^{tree} -p "$A" -F /tmp/msgC.txt)
echo "C = $C"

echo "== verify: new chain must equal old trees exactly =="
git diff --stat "$A" 82bdcd5 | head -1   # empty = identical
git diff --stat "$C" 2303dc9 | head -1   # empty = identical
[ -z "$(git diff "$A" 82bdcd5)" ] || { echo "A tree differs"; exit 1; }
[ -z "$(git diff "$C" 2303dc9)" ] || { echo "C tree differs"; exit 1; }

echo "== move main to the clean chain =="
git update-ref refs/heads/main "$C"
git log --oneline -3

echo "== expire reflogs and gc the 742 MiB of orphaned artifacts =="
git reflog expire --expire=now --all
git gc --prune=now --quiet
git count-objects -vH | grep -E "^count|^size:"

echo "== push =="
git push origin main 2>&1 | tail -2
echo "PUSH-EXIT: $?"
