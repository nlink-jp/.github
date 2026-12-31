#!/usr/bin/env bash
# published-vulns.test.sh — tests for scripts/published-vulns.py and for how
# check-org.sh reads it. Run: bash .github/tests/published-vulns.test.sh
#
# gh, go and govulncheck are stand-ins, so nothing here uses the network. A
# "binary" is the ELF magic and a word: "go:" makes it a Go binary, and each
# GO-… after it is a finding ("GO-1=v2" has a fix, "GO-1=" has none, "GO-1?" is
# reported for the module only).
set -u

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SCAN="$HERE/../scripts/published-vulns.py"
CHECK="$HERE/../scripts/check-org.sh"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

pass=0
fail=0
ok() { printf 'ok   - %s\n' "$1"; pass=$((pass + 1)); }
no() { printf 'FAIL - %s\n        %s\n' "$1" "$2"; fail=$((fail + 1)); }
is() { if [ "$2" = "$3" ]; then ok "$1"; else no "$1" "got: $2 | want: $3"; fi; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) no "$1" "not in: $2" ;; esac; }

BIN="$TMP/bin"; ROOT="$TMP/org"; REMOTE="$TMP/remote"; LOG="$TMP/log"
mkdir -p "$BIN" "$ROOT" "$REMOTE"
export REMOTE LOG PUBLISHED_VULNS_CACHE="$TMP/cache"

cat > "$BIN/gh" <<'EOS'
#!/usr/bin/env python3
import os, shutil, sys
a = sys.argv[1:]
if a[:2] == ["api", "graphql"]:
    if os.environ.get("GH_DOWN"):
        sys.exit("gh: could not connect")
    sys.stdout.write(open(os.environ["REMOTE"] + "/list.json").read())
elif a[:2] == ["release", "download"]:
    name, into = a[a.index("-p") + 1], a[a.index("-D") + 1]
    open(os.environ["LOG"], "a").write("download " + name + "\n")
    if not os.path.exists(os.environ["REMOTE"] + "/" + name):
        sys.exit("no assets match")
    shutil.copy(os.environ["REMOTE"] + "/" + name, into)
EOS
cat > "$BIN/go" <<'EOS'
#!/usr/bin/env python3
import os, sys
# As the real one: status 0 on a file that is not a Go binary, and no word
# about it when the file is not executable either (measured, go1.27.5).
if b"go:" in open(sys.argv[2], "rb").read():
    print(sys.argv[2] + ": go1.0.1")
elif os.access(sys.argv[2], os.X_OK):
    print(sys.argv[2] + ": could not read Go build info: not a Go executable", file=sys.stderr)
EOS
cat > "$BIN/govulncheck" <<'EOS'
#!/usr/bin/env python3
import json, os, sys
data = open(sys.argv[-1], "rb").read()
if sys.argv[1] == "-mode=extract":
    open(os.environ["LOG"], "a").write("extract\n")
    if b"broken" in data:
        sys.exit("govulncheck: unrecognized binary format")
    sys.stdout.buffer.write(data)
    sys.exit()
if b"unscannable" in data:
    sys.exit("govulncheck: database unavailable")
print(json.dumps({"config": {}}), json.dumps({"SBOM": {"go_version": "go1.0.1"}}, indent=1))
for word in data.split(b"go:")[1].decode().split():
    only_module = word.endswith("?")
    osv, _, fix = word.rstrip("?").partition("=")
    f = {"osv": osv, "trace": [{"module": "stdlib"} if only_module else {"module": "stdlib", "function": "F"}]}
    if fix:
        f["fixed_version"] = fix
    print(json.dumps({"finding": f}))
EOS
chmod +x "$BIN/gh" "$BIN/go" "$BIN/govulncheck"

# put DIR ASSET WORDS [MEMBER] — an archive holding one binary, a README and a
# non-Go executable.
put() {
  python3 - "$1/$2" "$3" "${4:-tool}" <<'EOS'
import io, sys, tarfile, zipfile
path, words, member = sys.argv[1:]
files = {member: b"\x7fELF" + words.encode(), "README.md": b"go: GO-README=v1", "app/Swift": b"\xcf\xfa\xed\xfe swift"}
if path.endswith(".zip"):
    with zipfile.ZipFile(path, "w") as z:
        for n, d in files.items():
            z.writestr(n, d)
else:
    with tarfile.open(path, "w:gz") as t:
        for n, d in files.items():
            i = tarfile.TarInfo(n); i.size = len(d); t.addfile(i, io.BytesIO(d))
EOS
}
# listing "repo archived tag asset..." ... — what GitHub answers, a page per repository
listing() {
  python3 - "$REMOTE" "$@" <<'EOS'
import hashlib, json, os, sys
remote, out = sys.argv[1], ""
for line in sys.argv[2:]:
    repo, archived, tag, *assets = line.split()
    nodes = []
    for a in assets:
        p = remote + "/" + a
        d = hashlib.sha256(open(p, "rb").read()).hexdigest() if os.path.exists(p) else "0" * 64
        nodes.append({"name": a, "digest": "sha256:" + d})
    rel = None if tag == "-" else {"tagName": tag, "releaseAssets": {"totalCount": len(nodes), "nodes": nodes}}
    out += json.dumps({"data": {"organization": {"repositories": {"nodes": [
        {"name": repo, "isArchived": archived == "yes", "latestRelease": rel}]}}}})
open(remote + "/list.json", "w").write(out)
EOS
}
scan() { : > "$LOG"; PATH="$BIN:$PATH" python3 "$SCAN" "$ROOT" 2>&1; }

put "$REMOTE" good-v1.zip 'go: GO-9=v2?'
put "$REMOTE" old-v2-mac.zip 'go: GO-2=v2 GO-1=v2' 'Old.app/Contents/Resources/old'
put "$REMOTE" old-v2-linux.tar.gz 'go: GO-3=v2 GO-4='
put "$REMOTE" gone-v1.zip 'go: GO-5=v2'
listing 'good no v1 good-v1.zip' 'old no v2 old-v2-mac.zip old-v2-linux.tar.gz' 'gone yes v1 gone-v1.zip' 'new no -'
out=$(scan)
is 'findings are gathered over a release, fixable apart from not; archived and unreleased are left out' "$out" \
'FAIL old v2: GO-1, GO-2, GO-3 — built with go1.0.1
NOTE old v2: GO-4 (no fix published) — built with go1.0.1
OK 3 3 2'
is 'each asset is downloaded and extracted once' "$(sort "$LOG" | uniq -c | awk '{print $1, $2}' | sort | tr '\n' ' ')" '1 download 1 download 1 download 3 extract '
is 'the next run says the same' "$(scan)" "$out"
is 'and downloads and extracts nothing' "$(cat "$LOG")" ''

mkdir -p "$ROOT/a-series/loc/dist"
put "$REMOTE" loc-v1.zip 'go: GO-6=v2'; cp "$REMOTE/loc-v1.zip" "$ROOT/a-series/loc/dist/"
listing 'loc no v1 loc-v1.zip'
has 'the copy in dist/ is read' "$(scan)" 'FAIL loc v1: GO-6'
is 'without a download when its sha256 is the published one' "$(cat "$LOG")" 'extract'
is 'what was kept for assets no longer current is dropped' "$(ls "$TMP/cache" | wc -l | tr -d ' ')" 1
put "$REMOTE" loc-v1.zip 'go: GO-7=v2'
listing 'loc no v1 loc-v1.zip'
has 'a dist/ copy that is not the published file is not taken for it' "$(scan)" 'FAIL loc v1: GO-7'
has 'the published one is downloaded' "$(cat "$LOG")" 'download loc-v1.zip'

listing 'miss no v1 miss-v1.zip'
out=$(scan)
has 'an asset that cannot be had is named' "$out" 'SKIP miss v1: miss-v1.zip: download failed'
has 'and not counted as examined' "$out" 'OK 0 0 1'
put "$REMOTE" bad-v1.zip 'go: broken'
listing 'bad no v1 bad-v1.zip'
has 'a Go binary that cannot be extracted is named' "$(scan)" 'SKIP bad v1: bad-v1.zip: tool: govulncheck -mode=extract: govulncheck: unrecognized'
has 'and again on the next run: a failure is not kept' "$(scan)" 'SKIP bad v1'
put "$REMOTE" db-v1.zip 'go: unscannable'
listing 'db no v1 db-v1.zip'
has 'a scan that fails is not a clean one' "$(scan)" 'SKIP db v1: db-v1.zip: govulncheck -mode=binary: govulncheck: database unavailable'
printf 'not a zip' > "$REMOTE/rot-v1.zip"
listing 'rot no v1 rot-v1.zip'
has 'a damaged archive is named' "$(scan)" 'SKIP rot v1: rot-v1.zip: BadZipFile'
is 'no listing is one skip and no OK' "$(GH_DOWN=1 scan)" 'SKIP the releases could not be listed: gh: could not connect'

# --- how check-org.sh reads it -------------------------------------------------
# org RC OUTPUT — check_published over a stand-in scanner
org() {
  printf '#!/bin/bash\ncat <<"EOF"\n%s\nEOF\nexit %s\n' "$2" "$1" > "$TMP/scanner"; chmod +x "$TMP/scanner"
  /bin/bash -c 'CHECK_ORG_LIB_ONLY=1 . "$1" /; errors=0; skipped=0; check_published "$2"; echo "errors=$errors skipped=$skipped"' _ "$CHECK" "$TMP/scanner" 2>&1
}
o=$(org 0 'OK 5 4 3')
has 'a clean scan passes' "$o" '[OK] published binaries: 5 Go binaries in 4 archives of 3 repositories'
has 'with nothing counted' "$o" 'errors=0 skipped=0'
o=$(org 0 $'FAIL a v1: GO-1 — built with go1.0.1\nFAIL b v1: GO-1 — built with go1.0.1\nOK 5 4 3')
has 'a fixable finding fails, by repository' "$o" '[NG] b v1: GO-1'
has 'as one error for the check' "$o" 'errors=1 skipped=0'
case "$o" in *'[OK]'*) no 'and prints no OK' "$o" ;; *) ok 'and prints no OK' ;; esac
o=$(org 0 $'NOTE a v1: GO-1 (no fix published) — built with go1.0.1\nOK 5 4 3')
has 'a finding without a fix is reported' "$o" '[!!] a v1: GO-1 (no fix published)'
has 'and fails nothing' "$o" 'errors=0 skipped=0'
o=$(org 0 $'SKIP a v1: x.zip: download failed\nOK 5 4 3')
has 'something not examined makes the run incomplete' "$o" 'errors=0 skipped=1'
case "$o" in *'[OK]'*) no 'and is not called OK' "$o" ;; *) ok 'and is not called OK' ;; esac
has 'a scanner that breaks is not a pass' "$(org 1 'Traceback')" 'errors=0 skipped=1'
has 'nor is one that ends without its count' "$(org 0 '')" 'errors=0 skipped=1'

echo "passed: $pass   failed: $fail"
[ "$fail" -eq 0 ]
