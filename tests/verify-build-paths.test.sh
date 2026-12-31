#!/usr/bin/env bash
# verify-build-paths.test.sh — tests for templates/verify-build-paths.py.
# Run: bash .github/tests/verify-build-paths.test.sh
set -u

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
GATE="$HERE/../templates/verify-build-paths.py"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

pass=0
fail=0
ok() { printf 'ok   - %s\n' "$1"; pass=$((pass + 1)); }
no() { printf 'FAIL - %s\n        %s\n' "$1" "$2"; fail=$((fail + 1)); }

OWNER=(--uid 0 --gid 0 --uname root --gname root)
# archive DIST NAME CONTENT — one release archive whose binary holds CONTENT
# between NUL bytes, as a compiler leaves it.
archive() {
  local s; s=$(mktemp -d "$TMP/s.XXXXXX")
  mkdir -p "$1" "$s/T.app/Contents"
  printf 'x\0%s\0y' "$3" > "$s/T.app/Contents/tool"
  case "$2" in
    *.zip) ( cd "$s" && zip -q -r "$1/$2" T.app ) ;;
    *)     ( cd "$s" && COPYFILE_DISABLE=1 tar --no-xattrs "${OWNER[@]}" -czf "$1/$2" T.app ) ;;
  esac
}
# accepts / refuses LABEL DIST VERSION [REASON]
accepts() { local o; if o=$(cd "$TMP" && python3 "$GATE" "$2" "$3" 2>&1); then ok "$1"; else no "$1" "$o"; fi; }
refuses() {
  local o
  if o=$(cd "$TMP" && python3 "$GATE" "$2" "$3" 2>&1); then no "$1" "accepted: $o"; return; fi
  case "$o" in *Traceback*) no "$1" "$o" ;; *"$4"*) ok "$1" ;; *) no "$1" "another reason: $o" ;; esac
}
me=$(id -un)

archive "$TMP/a" t-v1.0.0-darwin-arm64.zip 'github.com/nlink-jp/t/main.go'
archive "$TMP/a" t-v1.0.0-linux-amd64.tar.gz '/src/main.go'
accepts 'archives with relative and container paths pass' "$TMP/a" v1.0.0

archive "$TMP/b" t-v1.0.0-darwin-arm64.zip "$HOME/go/pkg/mod/x.go"
refuses 'the home directory in a zip is refused' "$TMP/b" v1.0.0 "$HOME/go/pkg/mod/x.go"

# The last archive is the broken one: a gate that stops after the first misses it.
archive "$TMP/c" t-v1.0.0-darwin-arm64.zip 'main.go'
archive "$TMP/c" t-v1.0.0-linux-arm64.tar.gz "/Users/$me/src/main.go"
refuses 'a later tar.gz is read too' "$TMP/c" v1.0.0 'linux-arm64.tar.gz'

archive "$TMP/d" t-v1.0.0-linux-amd64.tar.gz "/home/$me/src/main.go"
refuses 'the account under /home is refused' "$TMP/d" v1.0.0 "/home/$me/src"

archive "$TMP/e" t-v1.0.0-darwin-arm64.zip "$(cd "$TMP" && pwd -P)/main.go"
refuses 'a checkout outside the home is refused' "$TMP/e" v1.0.0 'names the machine'

archive "$TMP/f" t-v1.0.0-darwin-arm64.zip "/Users/${me}x/a.go /Users/${me}-b/a.go /Users/runner/work/a.cc"
accepts 'other accounts, also ones that begin alike, pass' "$TMP/f" v1.0.0

archive "$TMP/g" t-v1.0.0-darwin-arm64.zip 'main.go'
archive "$TMP/g" t-v0.9.0-darwin-arm64.zip "$HOME/main.go"
accepts 'an archive of another version is not judged' "$TMP/g" v1.0.0

mkdir -p "$TMP/h"
refuses 'no archive is a refusal'        "$TMP/h" v1.0.0 'no release archive'
refuses 'no dist directory is a refusal' "$TMP/none" v1.0.0 'no release archive'
refuses 'an empty version is a refusal'  "$TMP/a" '' 'usage'

mkdir -p "$TMP/i"; printf 'not a zip' > "$TMP/i/t-v1.0.0-darwin-arm64.zip"
refuses 'an unreadable zip is a refusal' "$TMP/i" v1.0.0 'cannot read'
mkdir -p "$TMP/j"; head -c 80 "$TMP/a/t-v1.0.0-linux-amd64.tar.gz" > "$TMP/j/t-v1.0.0-linux-amd64.tar.gz"
refuses 'a truncated tar.gz is a refusal' "$TMP/j" v1.0.0 'cannot read'

# A tar.gz names its builder in the owner fields as well.
OWNER=(--uid 0 --gid 0 --uname "$me" --gname root)
archive "$TMP/k" t-v1.0.0-linux-amd64.tar.gz 'main.go'
refuses 'an owner name beside uid 0 is refused' "$TMP/k" v1.0.0 "$me"
OWNER=(--uname root --gname root)
archive "$TMP/l" t-v1.0.0-linux-amd64.tar.gz 'main.go'
refuses 'a numeric owner behind root is refused' "$TMP/l" v1.0.0 'records the builder as owner'

# HOME=/ (or unset) must not turn every path into a leak, nor switch the check off.
o=$(cd "$TMP" && HOME=/ python3 "$GATE" "$TMP/a" v1.0.0 2>&1) && ok 'HOME=/ does not refuse every path' || no 'HOME=/ does not refuse every path' "$o"
o=$(cd "$TMP" && env -u HOME python3 "$GATE" "$TMP/c" v1.0.0 2>&1) && no 'without HOME the account is still refused' "$o" || ok 'without HOME the account is still refused'

echo
echo "passed: $pass   failed: $fail"
[ "$fail" -eq 0 ]
