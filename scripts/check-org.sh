#!/usr/bin/env bash
# check-org.sh — Health check for all nlink-jp series repositories.
#
# Usage:
#   ./check-org.sh [DEST_DIR]
#
# Exit code: 0 only when every repository was found AND every check
# ran AND passed. 1 when any check fails — or when anything was not
# checked (a repository not found locally, GitHub's listing unavailable, a
# child process that died), because what was not examined is not passing.

set -euo pipefail

SERIES=(
  chatops-series
  cli-series
  cybersecurity-series
  lab-series
  lib-series
  lite-series
  skills-series
  util-series
)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# default_dest — the org root this script belongs to: the script lives at
# <org-root>/.github/scripts/, so the root is two levels up. Deriving the
# root from $PWD was measured producing an all-green run that had checked
# nothing: invoked from the wrong cwd, every repo was "not found locally",
# the misses were warnings, and the summary still said "all checks
# passed". The caller's cwd must never decide what this script examines.
default_dest() { CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd; }

DEST="${1:-$(default_dest)}"
DEST="$(cd "$DEST" && pwd)"

PASS="[OK]"
FAIL="[NG]"
WARN="[!!]"

errors=0
skipped=0

# verdict ERRORS SKIPPED — the one summary line, and the exit status.
# A repository that was not examined is not a passing repository: skips
# make the run INCOMPLETE and the status non-zero, so a green summary
# always means "every repo examined, every check passed" — the check
# must never claim more than it verified.
verdict() {
  local errs="$1" skips="$2" msg=""
  if [ "$errs" -eq 0 ] && [ "$skips" -eq 0 ]; then
    echo "Result: all checks passed."
    return 0
  fi
  [ "$errs" -gt 0 ] && msg="$errs check(s) failed."
  if [ "$skips" -gt 0 ]; then
    [ -n "$msg" ] && msg="$msg "
    msg="${msg}INCOMPLETE — $skips item(s) not checked; see the $WARN lines above."
  fi
  echo "Result: $msg"
  return 1
}

# --- a child that died is not an empty answer ---------------------------------
# No process substitution in this script. macOS's bash 3.2 keeps the descriptor
# of each one until the shell runs an external command or the function returns,
# so a loop of builtins collects them; at descriptor 256 exactly, its
# add_fifo_list writes one byte past a 256-byte table. From there every child the
# shell forks dies at once (SIGTRAP, SIGBUS) — and a process substitution has no
# status to look at, so the findings it never printed read as "none". On
# 2026-12-16 the loop of check_mcp_protocol over 125 repositories had reached 265
# descriptors: its last searches died unseen, [OK] was printed over them, and the
# next external command was counted as a failed check.
#
# A list is therefore captured first, its status looked at, and then read:
#
#   lines=$(cmd) || survived $? "what cmd reads"
#   while IFS= read -r line; do [ -n "$line" ] || continue; ...; done <<< "$lines"
#
# (the guard, because a here-string of nothing is still one empty line).

run_section="start"  # what the run is checking, for the line a stop prints
stopped_at=""        # what the dead child was doing
settled_errors=0     # errors as of the last section that ended in good health
run_finished=0

# killed STATUS — true when STATUS says a signal ended the process. SIGPIPE
# (141) is not counted: that is a writer whose reader had read enough.
killed() { [ "$1" -gt 128 ] && [ "$1" -lt 160 ] && [ "$1" -ne 141 ]; }

# survived STATUS WHAT — returns when the child ended by itself, whatever its
# status (as a process substitution did); ends the shell with STATUS when a
# signal ended it. Inside $(...) that hands the status to the caller's own
# `survived`; in the run itself on_exit reports it.
survived() {
  killed "$1" || return 0
  stopped_at="$2"
  exit "$1"
}

# begin_section NAME — call before each section, and before the verdict. The
# damage above stays with the shell, so one that can still start a child now
# could do so all through the section it just finished: that section's errors
# are settled. This covers the places with no status to look at, such as an
# external command inside a condition.
begin_section() {
  local alive
  alive=$(echo alive) || survived $? "starting any child process"
  settled_errors=$errors
  run_section="$1"
}

# on_exit — the run's EXIT trap. A run that ends before its verdict says so: the
# section it stopped in counts neither as passed nor as failed.
on_exit() {
  local rc=$? why
  [ "$run_finished" -eq 0 ] || return 0
  if killed "$rc"; then why="a process died of signal $((rc - 128))"; else why="a command failed with status $rc"; fi
  echo ""
  echo "    $WARN the run stopped in \"$run_section\": $why${stopped_at:+ ($stopped_at)}"
  echo "         NOT checked: that section, whatever it printed above, and everything after it"
  verdict "$settled_errors" "$((skipped + 1))" || true
  exit 1
}

# listed NAME LIST — true when NAME is a line of LIST. No child process: this
# decides inside conditions, where a dead one would read as "not listed".
listed() {
  case $'\n'"$2"$'\n' in *$'\n'"$1"$'\n'*) return 0 ;; esac
  return 1
}

# --- the organization's repositories, as GitHub lists them --------------------
# GitHub is the authority on which repositories are archived, which have
# shipped, and what each one's latest release is. One `gh repo list` serves the
# whole run. The checks used to ask per repository — `gh release view` 92 times
# for the tap alone, about 40 s of the run, measured 2026-09-23 — and the
# listing's latestRelease gave the same answer for every one of them.
ORG_LIST_LIMIT=1000
org_repos=""        # name<TAB>isArchived<TAB>latest release tag, one per repo
org_repos_loaded=0
org_repos_state=""  # "ok", or why the listing is unavailable
archived_list=""    # names, one per line
released_list=""

# gh_repo_list — the raw listing, in org_repos' shape; status 127 when gh is
# absent. The only place this script lists the organization; tests replace it.
gh_repo_list() {
  command -v gh >/dev/null 2>&1 || return 127
  gh repo list nlink-jp --limit "$ORG_LIST_LIMIT" --json name,isArchived,latestRelease \
    --jq '.[] | [.name, (.isArchived | tostring), (.latestRelease.tagName // "")] | @tsv'
}

# load_org_repos — list once per run, and judge the listing. It is unusable
# when gh is absent or fails (offline, no auth), when it is empty, and when it
# is as long as the limit: gh stops there without saying so, and a repository
# cut off the end would read as unreleased and unarchived. An unusable listing
# is emptied, so nothing below can read part of one, and the run reports it
# once, as not checked.
load_org_repos() {
  local rc=0 n
  [ "$org_repos_loaded" -eq 1 ] && return 0
  org_repos_loaded=1
  org_repos=$(gh_repo_list 2>/dev/null) || rc=$?
  n=$(printf '%s' "$org_repos" | grep -c . || true)
  if [ "$rc" -eq 127 ]; then
    org_repos_state="gh is not installed"
  elif [ "$rc" -ne 0 ]; then
    org_repos_state="\`gh repo list nlink-jp\` failed (offline, or not logged in?) — run it by hand to see why"
  elif [ "$n" -eq 0 ]; then
    org_repos_state="\`gh repo list nlink-jp\` returned no repositories"
  elif [ "$n" -ge "$ORG_LIST_LIMIT" ]; then
    org_repos_state="the listing reached its limit of $ORG_LIST_LIMIT repositories and may be cut short — raise ORG_LIST_LIMIT"
  else
    org_repos_state=ok
  fi
  [ "$org_repos_state" = ok ] || org_repos=""
  archived_list=$(printf '%s\n' "$org_repos" | awk -F'\t' '$2 == "true" { print $1 }')
  released_list=$(printf '%s\n' "$org_repos" | awk -F'\t' '$3 != "" { print $1 }')
  return 0
}

# org_repos_ok — true when the listing loaded and can be trusted.
org_repos_ok() {
  load_org_repos
  [ "$org_repos_state" = ok ]
}

# latest_release NAME -> the repository's latest release tag; empty when it has
# none, is not in the listing, or the listing is unavailable. awk reads to the
# end: leaving at the match failed the printf behind it now and then, and under
# pipefail and `set -e` that ended the whole run with no verdict (2026-12-16).
latest_release() {
  load_org_repos
  printf '%s\n' "$org_repos" | awk -F'\t' -v n="$1" '$1 == n { print $3 }'
}

# --- archived repositories ---------------------------------------------------
# An archived repo is read-only, so it can never take a template update and
# must not be judged against live templates. When the listing is unavailable
# the umbrella catalog's "(archived)" marker stands in — best effort rather
# than a hard dependency, since this script is otherwise fully offline.

# is_archived NAME UMBRELLA_DIR
is_archived() {
  local name="$1" dir="$2"
  load_org_repos
  if [ -n "$archived_list" ]; then
    listed "$name" "$archived_list"
    return $?
  fi
  grep -q "\[$name\].*(archived)" "$dir/README.md" 2>/dev/null
}

# --- released repositories ---------------------------------------------------
# Used to catch a README that still calls a shipped tool unreleased — a claim
# that is true when written and only becomes false at the first release, which
# is why nothing catches it otherwise.

# has_release NAME — false when the listing is unavailable, so the check stays
# quiet rather than accusing every repo of lying.
has_release() {
  load_org_repos
  [ -n "$released_list" ] || return 1
  listed "$1" "$released_list"
}

# unreleased_claims — line filter: echoes README lines claiming nothing has
# shipped. Deliberately narrow; "pre-release smoke test" is a procedure, not a
# status, and must not trip this.
unreleased_claim_re='[Nn]ot yet released|[Nn]ot released yet|未リリース|プレリリース|[Pp]re-release[.:：]'

unreleased_claims() {
  grep -E "$unreleased_claim_re" || true
}

# --- leaked home directories -------------------------------------------------
# An absolute path like /Users/<name>/ in a tracked file publishes a username
# and a local directory layout. The hard part is telling a leak from an example:
# docs and tests are full of legitimate fake homes (/Users/you, /Users/test,
# /Users/tester, /Users/yourname, /home/u), and an allowlist of invented names
# is a losing game — flagging them all is how a check gets ignored.
#
# So this matches on the *account name* instead, supplied by the caller. In
# practice that is whoever runs this script, which is precisely the
# pasted-from-my-machine case that produces real leaks.
#
# Limitation, stated rather than papered over: a username belonging to some
# other machine is not detected. For a single-operator org that is the whole
# population; for a team, pass every account you want covered.

# home_path_leaks ACCOUNT... — line filter: echoes lines naming one of these
# accounts under /Users or /home.
home_path_leaks() {
  local re
  [ "$#" -gt 0 ] || { cat >/dev/null; return 0; }
  re=$(printf '%s|' "$@")
  grep -E "/(Users|home)/(${re%|})([^A-Za-z0-9._-]|$)" || true
}

# local_accounts — the account names this machine could leak.
local_accounts() {
  { id -un 2>/dev/null; [ -n "${HOME:-}" ] && basename "$HOME"; } | sort -u | grep -v '^$'
}

# --- cask macOS floor --------------------------------------------------------
# A cask's `depends_on macos:` is what Homebrew checks before installing. The
# shared template defaults it to :big_sur, and nothing fails when that is wrong:
# the cask installs on a Mac the app cannot launch on. Ten casks stood that way,
# two of them re-issued after the lesson had been written down. The deployment
# target in Package.swift is the fact; the cask has to say the same.

# package_macos_major PACKAGE_SWIFT -> the deployment target's major version,
# from `.macOS(.v14)` or `.macOS("26.0")`. Empty when there is none.
package_macos_major() {
  sed -n -E \
    -e 's/.*\.macOS\(\.v([0-9]+)\).*/\1/p' \
    -e 's/.*\.macOS\("([0-9]+)[^"]*"\).*/\1/p' "$1" 2>/dev/null | head -1
}

# macos_symbol_for MAJOR -> Homebrew's symbol for that release. The names are
# not the marketing names; the authority is `brew ruby -e 'puts
# MacOSVersion::SYMBOLS'`. An unknown major prints nothing, and the caller
# fails rather than skips: a new macOS every year must not quietly switch this
# check off.
macos_symbol_for() {
  case "$1" in
    11) echo ":big_sur" ;;   12) echo ":monterey" ;; 13) echo ":ventura" ;;
    14) echo ":sonoma" ;;    15) echo ":sequoia" ;;  26) echo ":tahoe" ;;
    27) echo ":golden_gate" ;;
  esac
}

# cask_macos_floor CASK_RB -> the symbol in `depends_on macos:`, whether written
# bare (`:sonoma`) or as a comparison (`">= :sonoma"`). Empty when absent.
cask_macos_floor() {
  sed -n -E 's/^[[:space:]]*depends_on[[:space:]]+macos:[[:space:]]*"?(>=[[:space:]]*)?(:[a-z_]+)"?.*/\2/p' "$1" 2>/dev/null | head -1
}

# --- language mirrors -------------------------------------------------------
# CONVENTIONS.md separates documents by language: README.md paired with
# README.ja.md, docs/en/x.md paired with docs/ja/x.ja.md, and no flat docs/
# tree. Nothing held any series member to that, and a sweep on 2026-09-21 found
# 24 documents with no counterpart, 22 Japanese files without the .ja.md
# suffix, and one repository whose Japanese records were filed under docs/en.
# A rule nobody checks is a rule that drifts.

# ja_counterpart PATH -> where the Japanese counterpart of an English document
# belongs. README.md pairs with README.ja.md at the root; docs/en/<rel>.md pairs
# with docs/ja/<rel>.ja.md.
ja_counterpart() {
  case "$1" in
    README.md) echo "README.ja.md" ;;
    docs/en/*.md) echo "docs/ja/${1#docs/en/}" | sed -E 's/\.md$/.ja.md/' ;;
  esac
}

# en_counterpart PATH -> the English counterpart of a Japanese document.
en_counterpart() {
  case "$1" in
    README.ja.md) echo "README.md" ;;
    docs/ja/*.ja.md) echo "docs/en/${1#docs/ja/}" | sed -E 's/\.ja\.md$/.md/' ;;
  esac
}

# mirror_problems REPO_DIR — one line per document whose counterpart is missing,
# whose name lacks the .ja.md suffix, or which sits in a flat docs/ tree.
# Silent when the repository is consistent.
#
# The listing is classified here rather than by pathspec on purpose: in a git
# pathspec `*` matches slashes as well, so `docs/*.md` also selects
# docs/en/adr/0001-x.md and every document looks misfiled.
mirror_problems() {
  local dir="$1" rel want docs
  [ -d "$dir" ] || return 0
  docs=$(cd "$dir" && git ls-files README.md README.ja.md docs 2>/dev/null) || survived $? "listing the documents of $dir"
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    case "$rel" in
      *.md) ;;
      *) continue ;;
    esac
    case "$rel" in
      README.md|docs/en/*)
        want=$(ja_counterpart "$rel")
        [ -n "$want" ] || continue
        [ -f "$dir/$want" ] || echo "$rel: no Japanese counterpart at $want"
        ;;
      README.ja.md|docs/ja/*)
        case "$rel" in
          *.ja.md)
            want=$(en_counterpart "$rel")
            [ -z "$want" ] || [ -f "$dir/$want" ] || echo "$rel: no English counterpart at $want"
            ;;
          *) echo "$rel: a Japanese document needs the .ja.md suffix" ;;
        esac
        ;;
      docs/*)
        # A layout warning, not a missing document: the text exists and reads
        # fine, it is only filed where the convention does not put it. Held
        # apart so a repository that satisfies the pairing rules can still be
        # green while the org works through the layout.
        echo "WARN $rel: documents are separated by language (docs/en, docs/ja)"
        ;;
    esac
  done <<< "$docs"
}

# --- document references -----------------------------------------------------
# The mirror check above compares a pair of documents to each other, and a pair
# can be flawless while every link *into* it is dead. The 2026-09-21 language
# split proved it: the pairs came out symmetric, and 55 markdown links across 6
# repositories still pointed at paths the split had moved — including release
# entries in CHANGELOG.md, where the link is the reader's only route to the
# record. Nothing resolved a reference, so nothing noticed.

# doc_link_targets — reads document paths on stdin, one per line, relative to
# the working directory, and prints "PATH<TAB>TARGET" for each relative link,
# or "PATH<TAB>" alone (an empty target) for a document it could not open.
#
# Code is excluded: a path inside a fenced block or an inline span is shown to
# the reader as text, not offered as a link, so `docs/adr/0009` in a command
# example is not a broken reference. External schemes, protocol-relative and
# absolute paths are left alone — this check resolves what the repository owns.
# Upstream copies carry their own broken references and are not ours to fix.
#
# One awk reads every document, opening and closing each in turn. It used to
# run once per document from a process substitution inside broken_links, and
# bash 3.2 keeps those open until the function returns: lib-series/toml's 758
# documents ran out of descriptors at about the 250th, and the rest went
# unread with no failure. LC_ALL=C because the patterns are ASCII and a UTF-8
# locale makes macOS awk give up on a file at its first invalid byte —
# toml-test's invalid/encoding cases are exactly such files.
doc_link_targets() {
  LC_ALL=C awk '
    {
      f = $0
      if (f == "" || f ~ /^(third_party|vendor|Vendor|node_modules)\//) next
      fence = 0
      while ((r = (getline line < f)) > 0) {
        if (line ~ /^[[:space:]]*```/) { fence = !fence; continue }
        if (fence) continue
        gsub(/`[^`]*`/, "", line)
        while (match(line, /\[[^]]*\]\([^)[:space:]]+\)/)) {
          m = substr(line, RSTART, RLENGTH)
          line = substr(line, RSTART + RLENGTH)
          sub(/^\[[^]]*\]\(/, "", m)
          sub(/\)$/, "", m)
          sub(/#.*$/, "", m)
          if (m != "" && m !~ /^[a-zA-Z][a-zA-Z0-9+.-]*:/ && m !~ /^\// ) print f "\t" m
        }
      }
      if (r < 0) print f "\t"
      close(f)
    }
  '
}

# broken_links REPO_DIR — one line per link whose target does not exist, and
# one per tracked document that could not be read. Silent when every reference
# resolves.
broken_links() {
  local dir="$1" pairs rel base target
  [ -d "$dir" ] || return 0
  # Here a pathspec's `*` matching slashes is what is wanted: every .md in the
  # repository, at any depth. core.quotePath=false gives a non-ASCII name as
  # itself; quoted ("docs/ja/\346...") it names no file.
  pairs=$(cd "$dir" && git -c core.quotePath=false ls-files '*.md' '*.toml' 2>/dev/null \
    | doc_link_targets) || { echo "the documents could not be read"; return 0; }
  # A here-document, not a process substitution: one redirection, closed when
  # the loop ends.
  while IFS="$(printf '\t')" read -r rel target; do
    [ -n "$rel" ] || continue
    if [ -z "$target" ]; then echo "$rel: could not be read"; continue; fi
    base=$(dirname "$rel")
    # Resolved by cd'ing to the document's own directory, so ../ and ./
    # behave exactly as they do for a reader following the link. The subshell
    # keeps the caller's working directory out of it.
    ( cd "$dir/$base" && [ -e "$target" ] ) || echo "$rel -> $target"
  done <<EOF
$pairs
EOF
}

# --- release-gate form ---------------------------------------------------------
# The CLI release gate's last block used to chain unzip, the packaged binary's
# --version and spctl into one statement ending in `|| true`. The escape covered
# all of it: a zip that did not unpack, or a binary that did not run, exited 0
# and the release uploaded it. Measured against both forms with a six-state
# exercise, the open form accepts three of the six (another tag, does not
# unpack, does not run).
#
# 59 repositories carried it; all were converted on 2026-09-21
# (scripts/close-verify-release-gate.py, exercised by
# scripts/exercise-release-gate.sh). This check exists so a hand-edited recipe,
# or one pasted from an old copy, cannot bring it back: the template it would
# come from is already fixed, so what is left to guard is the copy.

# recipe_lines MAKEFILE TARGET -> the recipe of TARGET as make reads it: the
# tab-indented lines after its rule line, and their continuations. Blank and
# comment-only lines between them are skipped rather than taken as the end —
# make ignores them there too.
recipe_lines() {
  awk -v rule="$2:" '
    inside {
      if (cont || /^\t/) { print; cont = /\\$/; next }
      if (/^[ \t]*(#|$)/) next
      inside = 0
    }
    index($0, rule) == 1 { inside = 1; cont = 0 }
  ' "$1"
}

# open_release_gate MAKEFILE — non-empty when the file has a verify-release
# target whose recipe still ends its check chain in `|| true` instead of
# judging each step and exiting on rc. GUI (.app) gates are a different recipe
# — stapler validate, no `|| true` — and are silent here.
#
# Both markers are read from the verify-release recipe alone. Read from the
# whole file, an `exit $$rc` in any other target counted as closing the gate:
# web-fetch's e2e target carries one, and its open gate passed this check.
open_release_gate() {
  local f="$1" body
  [ -f "$f" ] || return 0
  grep -q '^verify-release:' "$f" || return 0
  body=$(recipe_lines "$f" verify-release)
  case "$body" in *'exit $$rc'*) return 0 ;; esac
  case "$body" in *'head -2 || true'*) ;; *) return 0 ;; esac
  echo "verify-release chains its checks into one statement ending in '|| true'"
}

# --- linux archive metadata ----------------------------------------------------
# macOS tar writes each file's extended attributes into a .tar.gz in two shapes:
# ._ AppleDouble members, which COPYFILE_DISABLE=1 stops, and LIBARCHIVE.xattr /
# SCHILY.xattr pax headers, which --no-xattrs stops. GNU tar extracts the first
# as stray ._ files and reports the second as unknown keywords. 61 repositories
# archived with a plain `tar -czf`; all were converted on 2026-09-23, and their
# verify-release lists each Linux archive with --options 'tar:!mac-ext' — a
# plain listing on macOS folds ._ members away, so a ._ check over it can never
# fire. As with check 15, the template is fixed and what is left is the copy.

# tar_create_lines MAKEFILE — the non-comment lines that create a tar archive:
# `tar` followed by a short-option cluster holding c (-czf, -cf, -cJf) or
# --create. Listing (-tzf) and extraction (-xzf) are not creation, and the option
# must be tar's own: `tar -xzOf a.tar.gz b | grep -acF v` creates nothing.
tar_create_lines() {
  awk '
    /^[ \t]*#/ { next }
    { l = " " $0 " " }
    l ~ /[ \t;&|(]tar[ \t]([^;&|]*[ \t])?(-[A-Za-z]*c[A-Za-z]*|--create)[ \t]/ { print }
  ' "$1"
}

# linux_tar_metadata MAKEFILE — non-empty when a line creates a tar archive
# without both COPYFILE_DISABLE=1 and --no-xattrs, or without naming root as the
# owner (tar records the account that runs it), or when the file creates one
# and its verify-release recipe never lists with --options 'tar:!mac-ext', or
# never reads the archives' pax headers (python3 tarfile's pax_headers). The
# first form of that check grepped the decompressed stream for the keywords,
# which also matches file text: slack-router ships CHANGELOG.md, whose entry
# names LIBARCHIVE.xattr, and its clean v0.4.0 archives were refused.
linux_tar_metadata() {
  local f="$1" lines line body
  [ -f "$f" ] || return 0
  lines=$(tar_create_lines "$f")
  [ -n "$lines" ] || return 0
  while IFS= read -r line; do
    case "$line" in
      *COPYFILE_DISABLE=1*--no-xattrs*) ;;
      *)
        line="${line#"${line%%[![:space:]]*}"}"
        echo "creates a tar archive without COPYFILE_DISABLE=1 and --no-xattrs: ${line:0:90}"
        return 0 ;;
    esac
    case "$line" in
      *"--uid 0 --gid 0 --uname root --gname root"*) ;;
      *)
        echo "creates a tar archive that records the builder as owner (no --uid 0 --gid 0 --uname root --gname root)"
        return 0 ;;
    esac
  done <<< "$lines"
  grep -q '^verify-release:' "$f" || return 0
  body=$(recipe_lines "$f" verify-release)
  case "$body" in *"tar:!mac-ext"*) ;; *)
    echo "verify-release does not list its tar archives with --options 'tar:!mac-ext'"
    return 0 ;;
  esac
  case "$body" in *pax_headers*) ;; *)
    echo "verify-release does not read its tar archives' pax headers (a grep of the stream matches file text)" ;;
  esac
}

# --- app zip gate --------------------------------------------------------------
# templates/verify-app-zip.sh judges the .app release zip users download: no
# "._" AppleDouble entries (a plain `unzip` puts them inside the bundle and
# breaks its seal — 18 of 19 GUI releases carried them) and an app icon
# (m5-system-panel v0.1.0 shipped without one). Both passed every other gate.
# All 19 GUI repositories call it from verify-release since 2026-09-27; this
# check is what makes a new GUI carry it too — the iconless release was a new
# repository, which a sweep of the existing ones cannot reach.

# missing_app_icon_gate MAKEFILE — non-empty when the Makefile builds an .app
# (it runs `stapler validate` somewhere) but its verify-release recipe does not
# call verify-app-zip.sh. The call is looked for in the recipe alone, for the
# reason open_release_gate gives: a marker in another target is not the gate.
missing_app_icon_gate() {
  local f="$1" body
  [ -f "$f" ] || return 0
  grep -q 'stapler validate' "$f" || return 0
  if ! grep -q '^verify-release:' "$f"; then
    echo "builds an .app but has no verify-release target"
    return 0
  fi
  body=$(recipe_lines "$f" verify-release)
  case "$body" in *verify-app-zip.sh*) return 0 ;; esac
  echo "verify-release does not call scripts/verify-app-zip.sh on the release zip"
}

# app_zip_metadata MAKEFILE — the lines of an .app-building Makefile that zip
# with ditto (-c and -k) without both --norsrc and --noextattr. Without them
# ditto stores extended attributes as "._" entries; the gate above refuses the
# result, and this names the line that makes it, as check 17 does for tar.
app_zip_metadata() {
  local f="$1"
  [ -f "$f" ] || return 0
  grep -q 'stapler validate' "$f" || return 0
  awk '
    /^[ \t]*#/ { next }
    { l = " " $0 " " }
    l ~ /[ \t\/]ditto[ \t]/ && l ~ /[ \t]-c[ \t]/ && l ~ /[ \t]-k[ \t]/ &&
      !(l ~ /[ \t]--norsrc[ \t]/ && l ~ /[ \t]--noextattr[ \t]/) { print }
  ' "$f"
}

# --- build-path gate -----------------------------------------------------------
# A compiler writes the absolute path of every source file into the binary, and
# with it this machine's account name and directory layout. 90 of 99 tools'
# current releases carried them on 2026-12-24, past every gate there was.
# templates/verify-build-paths.py reads the finished archives; this check is
# what makes a repository call it. It does not judge the compiler flags: the
# archives are where a missing one shows, whatever the language.

# missing_build_path_gate MAKEFILE — non-empty when the Makefile has a
# verify-release target whose recipe does not call verify-build-paths.py, read
# from the recipe alone as in open_release_gate. A comment is not a call.
missing_build_path_gate() {
  local f="$1" body
  [ -f "$f" ] || return 0
  grep -q '^verify-release:' "$f" || return 0
  body=$(recipe_lines "$f" verify-release | awk '!/^[ \t]*@?[ \t]*#/')
  case "$body" in *verify-build-paths.py*) return 0 ;; esac
  echo "verify-release does not call scripts/verify-build-paths.py on the release archives"
}

# --- vulnerability gate --------------------------------------------------------
# A Go release is built past `govulncheck`: the target that makes the release
# depends on one that runs it, so a known vulnerability stops the build instead
# of being a step someone has to remember. A sweep on 2026-11-14 found released
# binaries carrying reachable advisories that the source had long since fixed,
# and others built with a toolchain several patch releases behind; every Go
# repository with a release target was given the gate that day. This check is
# what keeps a new repository, or a rewritten Makefile, from leaving it out.
#
# Limits, stated. It reads the Makefile; it does not run govulncheck, so it says
# the gate is wired, not that the tree is clean today. It does not judge which
# platforms the gate scans either: a recipe that scans the host's build alone
# passes here. And a library has no release target, so nothing here reaches it:
# its consumers' gates see what they link.

# go_makefiles DIR — the Makefiles that build Go in a repository: each one that
# sits beside a go.mod, at the root or one directory down (a Wails project
# keeps both under app/). Vendored and third-party trees are not the
# repository's own build.
go_makefiles() {
  local d="$1" sub
  [ -f "$d/go.mod" ] && [ -f "$d/Makefile" ] && echo "$d/Makefile"
  for sub in "$d"/*/; do
    sub="${sub%/}"
    case "${sub##*/}" in third_party|vendor|node_modules|testdata) continue ;; esac
    [ -f "$sub/go.mod" ] && [ -f "$sub/Makefile" ] && echo "$sub/Makefile"
  done
  return 0
}

# ungated_release_targets MAKEFILE — the release targets of the Makefile that
# do not reach govulncheck, one per line; nothing when every one does, or when
# there is none. A release target is `package`, and any other target whose
# recipe notarizes (it names notarize-darwin*.sh or notarytool): slack-router
# releases through `release`, lite-rag through `dist-darwin`. A target reaches
# govulncheck when it, or anything it depends on however indirectly, has a
# recipe line whose command is `govulncheck` or `$(GOVULNCHECK)` — after the
# `@`, `-` and `+` prefixes and any `NAME=value` words that set its environment
# (`CGO_ENABLED=0 GOOS=$$os GOARCH=$$arch govulncheck ./...`, the line of the
# per-platform loop), nothing else. A continued recipe is read line by line, so
# that loop's own line counts. A mention is not a run: an `echo` naming it and
# the `go install` that fetches it do not count, and neither does a call hidden
# behind another command (`cd app && govulncheck`), which is reported so that
# it gets written plainly.
#
# Compared on 2026-11-14 with `make -n <target> | grep govulncheck` over all 79
# Makefiles this applies to: the two agreed on every one.
ungated_release_targets() {
  local f="$1"
  [ -f "$f" ] || return 0
  awk '
    # A rule line is held in `pending` until its continuations are joined.
    function close_rule(   i, head, rest) {
      if (pending == "") return
      head = pending; pending = ""
      rest = head; sub(/^[^:]*:/, "", rest); sub(/^:/, "", rest)
      sub(/[ \t]*#.*$/, "", rest); gsub(/\|/, " ", rest)
      sub(/:.*$/, "", head)
      ncur = split(head, cur, /[ \t]+/)
      for (i = 1; i <= ncur; i++) {
        if (cur[i] == "") continue
        if (!(cur[i] in seen)) { seen[cur[i]] = 1; order[++norder] = cur[i] }
        prereq[cur[i]] = prereq[cur[i]] " " rest
      }
    }
    function reaches(t,   n, i, p) {
      if (t in visiting) return 0
      visiting[t] = 1
      if (t in runs) return 1
      n = split(prereq[t], p, /[ \t]+/)
      for (i = 1; i <= n; i++) if (p[i] != "" && reaches(p[i])) return 1
      return 0
    }
    pending != "" && cont {
      sub(/\\$/, "", pending); pending = pending " " $0
      cont = /\\$/; if (!cont) close_rule()
      next
    }
    /^\t/ {
      if (ncur == 0) next
      line = $0; sub(/^\t[ \t]*/, "", line); sub(/^[-@+]+[ \t]*/, "", line)
      if (line ~ /^#/) next
      split(line, w, /[ \t]+/)
      c = 1; while (w[c] ~ /^[A-Za-z_][A-Za-z0-9_]*=/) c++
      for (i = 1; i <= ncur; i++) {
        if (cur[i] == "") continue
        if (w[c] == "govulncheck" || w[c] == "$(GOVULNCHECK)") runs[cur[i]] = 1
        if (line ~ /notarize-darwin|notarytool/) notar[cur[i]] = 1
      }
      next
    }
    /^[^\t#=:]+:([^=]|$)/ { pending = $0; cont = /\\$/; if (!cont) close_rule(); next }
    /^[ \t]*(#|$)/ { next }
    { ncur = 0 }
    END {
      for (k = 1; k <= norder; k++) {
        t = order[k]
        if (t != "package" && !(t in notar)) continue
        split("", visiting)
        if (!reaches(t)) print t
      }
    }
  ' "$f"
}

# --- Go formatting ---------------------------------------------------------------
# A Go repository's tracked source is what gofmt writes. golangci-lint v2 runs
# gofmt only when `formatters:` enables it, and most of the organization's Go
# repositories run no linter at all, so a drifted file passed every local gate:
# on 2026-11-30 twenty repositories held 56 such files, and nothing had caught
# one. This check reads the tree itself, so it holds every Go repository —
# linted or not, tool or library.
#
# Limits, stated. It reads tracked files only: what a clone holds, not a
# scratch file beside it. testdata/, vendor/, third_party/ and node_modules/
# are left out — testdata holds Go that is malformed on purpose, and the rest
# is someone else's code. It runs the gofmt on PATH, which may disagree with an
# older one in an edge case; the remedy is the repository's own `go fmt`.

# is_go_repo DIR — DIR holds a go.mod at its root or one directory down (a
# Wails project keeps it under app/). A Makefile is not asked for: a library
# has none and is still Go.
is_go_repo() {
  local d="$1" sub
  [ -f "$d/go.mod" ] && return 0
  for sub in "$d"/*/; do
    sub="${sub%/}"
    case "${sub##*/}" in third_party|vendor|node_modules|testdata) continue ;; esac
    [ -f "$sub/go.mod" ] && return 0
  done
  return 1
}

# gofmt_drift DIR — the tracked .go files of the repository at DIR that gofmt
# would rewrite, one per line, relative to DIR; a file gofmt cannot parse is
# listed as "<path> (does not parse)". Nothing when every file is formatted. One
# gofmt runs for the whole repository; only when it fails to read a file is
# each file run on its own, to say which.
gofmt_drift() {
  local d="$1" f out tracked rc=0
  local -a files=()
  tracked=$(git -C "$d" ls-files -z -- '*.go' 2>/dev/null | tr '\0' '\n') || survived $? "listing the Go files of $d"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    case "/$f" in */testdata/*|*/vendor/*|*/third_party/*|*/node_modules/*) continue ;; esac
    [ -f "$d/$f" ] && files+=("$f")
  done <<< "$tracked"
  [ "${#files[@]}" -gt 0 ] || return 0
  out=$(cd "$d" && gofmt -l -- "${files[@]}" 2>/dev/null) || rc=$?
  if [ "$rc" -eq 0 ]; then
    [ -z "$out" ] || printf '%s\n' "$out"
    return 0
  fi
  for f in "${files[@]}"; do
    rc=0
    out=$(cd "$d" && gofmt -l -- "$f" 2>/dev/null) || rc=$?
    if [ "$rc" -ne 0 ]; then
      echo "$f (does not parse)"
    elif [ -n "$out" ]; then
      echo "$f"
    fi
  done
  return 0
}

# --- running images (this machine) is NOT here; see scripts/stale-running-images.sh
# --- bundled CLI (GUI apps that ship a sibling CLI inside them) ----------------
# Six GUIs copy a sibling CLI into Contents/Resources, and a release build
# resolves that bundled copy first — no environment variable can redirect it. So
# a CLI release reaches those GUIs' users only when the GUI is rebuilt and
# released too. That follow-up was missed twice in one day (image-forge-gui,
# active-lens-gui), both times caught by the maintainer rather than by anything
# here. Each bundler's Makefile now pins the CLI it ships (CLI_VERSION, enforced
# by its own verify-release); this compares the pin with the CLI's latest release.
#
# Limit, stated: the pin says what the next GUI build will bundle, not what the
# published GUI contains. A pin that was bumped but never released reads green
# here; the tap-currency check and the release checklist cover that half.

# bundled_cli_pin MAKEFILE -> "<cli> <pin>" for a GUI that bundles a sibling
# CLI, "<cli> -" when it bundles one without a pin, and nothing otherwise.
bundled_cli_pin() {
  local f="$1" cli pin
  [ -f "$f" ] || return 0
  cli=$(sed -n -E 's|^CLI_BIN[[:space:]]*[?:]?=.*\.\./([a-z0-9-]+)/dist/.*|\1|p' "$f" | head -1)
  [ -n "$cli" ] || return 0
  pin=$(sed -n -E 's/^CLI_VERSION[[:space:]]*[?:]?=[[:space:]]*([^[:space:]#]+).*/\1/p' "$f" | head -1)
  printf '%s %s\n' "$cli" "${pin:--}"
}

# --- TOML decoding (organization ADR-026) --------------------------------------
# The organization's Go code reads TOML with github.com/nlink-jp/toml. A module
# that requires BurntSushi/toml or pelletier/go-toml itself is how the 27
# consumers migrated on 2026-11-04 began. One that receives it only through
# another third-party dependency cannot drop it by changing an import, and is
# reported rather than failed (markdown-viewer, through viper, was the one
# until it was archived on 2026-11-30).

# toml_third_party GOMOD -> one line per third-party TOML module the module
# requires: "fail <module>" when go.mod requires it directly or the module's
# own Go code imports it (a `// indirect` mark does not excuse an import: one
# consumer carried exactly that wrong mark), "indirect <module>" when go.mod
# marks it indirect and none of the module's own Go files imports it. Vendored
# trees, a repository-local module cache (`.go/`) and `third_party/` are not
# the module's own code. Nothing when the module requires neither.
toml_third_party() {
  local gm="$1" dir line mod requires
  [ -f "$gm" ] || return 0
  dir=$(dirname "$gm")
  requires=$(grep -E 'github\.com/(BurntSushi/toml|pelletier/go-toml)' "$gm" | grep -v -E '^[[:space:]]*//') || survived $? "reading $gm"
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    mod=$(printf '%s\n' "$line" | grep -o -E 'github\.com/(BurntSushi/toml|pelletier/go-toml(/v2)?)' | head -1)
    [ -n "$mod" ] || continue
    if printf '%s\n' "$line" | grep -q '// indirect' \
      && ! grep -rqF --include='*.go' --exclude-dir=vendor --exclude-dir=.go --exclude-dir=third_party "\"$mod" "$dir"; then
      printf 'indirect %s\n' "$mod"
    else
      printf 'fail %s\n' "$mod"
    fi
  done <<< "$requires"
}

# --- MCP protocol module (organization ADR-030 §6) -----------------------------
# The MCP protocol lives in github.com/nlink-jp/mcp. Twelve servers echoing the
# requested version was one of several places where copies of the same protocol
# code had misread the specification differently. What can rot silently: a
# consumer left below the floor, a server built on another protocol layer, and
# code outside the module spelling the handshake itself again.
#
# The names below are ADR-030 §6's, and change only with it: a test program
# outside _test.go that stands in for a peer is named by file; a line in code
# that ships is named by its text, so any other spelling in that file fails.
# The floor every consumer requires at least (ADR-031 §3; it replaced ADR-030
# §6's "newest tag"). Raised only for a release every consumer must have, in
# the same commit as ADR-031 §3's table.
MCP_FLOOR=v0.3.0
# The conventions module's floor (ADR-031 §3), under the same rule.
MCPTOOL_FLOOR=v0.1.1
# A server taking work_dir — any package importing mcptool/workdir — needs at
# least this: earlier, a required work_dir left out was refused as
# missing_argument, before _meta (ADR-021 §2) and work_dir_required (§4).
MCPTOOL_WORKDIR_FLOOR=v0.1.5

MCP_EXEMPT_FILES=(
  cli-series/gem-agent/tools/coverageprobe/serve.go
  cli-series/gem-agent/tools/evidenceprobe/serve.go
  cli-series/lagent/bench/mcpfixture/main.go
  cli-series/lagent/bench/mcpfixture/tickets.go
  cybersecurity-series/doh-lookup/scripts/e2e.sh
  cybersecurity-series/malware-lookup/scripts/e2e.sh
  cybersecurity-series/otx-lookup/scripts/e2e.sh
  cybersecurity-series/rdns-lookup/scripts/e2e.sh
  util-series/brave-search/scripts/e2e.sh
  util-series/web-fetch/scripts/e2e.sh
)
# path<TAB>the line's text without its indentation. Empty since the relays
# tell the era probe through nlink-jp/mcp's Tracker.IsEraProbe (ADR-031 §4);
# loops over it stay guarded for bash 3.2's set -u.
MCP_EXEMPT_LINES=()
MCP_THIRD_PARTY='github\.com/(mark3labs/mcp-go|modelcontextprotocol/go-sdk)'

# mcp_latest_tag DIR -> the newest version tag of the module's checkout, by
# version order (not the tag HEAD happens to sit on).
mcp_latest_tag() {
  git -C "$1" tag --list 'v*' --sort=-v:refname 2>/dev/null | head -1 || true
}

# mcp_require_findings GOMOD LATEST -> "stale <version>" when the module
# requires nlink-jp/mcp at another version than LATEST, and "third-party
# <module>" for each other MCP protocol layer it requires. Commented-out lines
# are not requirements. Nothing when the module requires neither.
mcp_require_findings() {
  local gm="$1" floor="$2" ver
  [ -f "$gm" ] || return 0
  ver=$(grep -v -E '^[[:space:]]*//' "$gm" | grep -o -E 'github\.com/nlink-jp/mcp v[^[:space:]]+' | awk '{print $2}' | head -1 || true)
  if [ -n "$ver" ] && mcp_version_below "$ver" "$floor"; then
    printf 'stale %s\n' "$ver"
  fi
  grep -v -E '^[[:space:]]*//' "$gm" | grep -o -E "$MCP_THIRD_PARTY" | sort -u | sed 's/^/third-party /' || true
}

# mcptool_require_findings GOMOD FLOOR -> "stale <version>" when the module
# requires nlink-jp/mcptool below FLOOR. Commented-out lines are not
# requirements. Nothing when it does not require mcptool.
mcptool_require_findings() {
  local gm="$1" floor="$2" ver
  [ -f "$gm" ] || return 0
  ver=$(grep -v -E '^[[:space:]]*//' "$gm" | grep -o -E 'github\.com/nlink-jp/mcptool v[^[:space:]]+' | awk '{print $2}' | head -1 || true)
  if [ -n "$ver" ] && mcp_version_below "$ver" "$floor"; then
    printf 'stale %s\n' "$ver"
  fi
}

# mcptool_workdir_findings GOMOD FLOOR -> "stale <version>" when a Go file of
# the module imports github.com/nlink-jp/mcptool/workdir and the module
# requires nlink-jp/mcptool below FLOOR. Nothing otherwise.
mcptool_workdir_findings() {
  local gm="$1" floor="$2" dir ver
  [ -f "$gm" ] || return 0
  dir=$(dirname "$gm")
  grep -rqE --include='*.go' --exclude-dir=vendor --exclude-dir=.git '"github\.com/nlink-jp/mcptool/workdir"' "$dir" 2>/dev/null || return 0
  ver=$(grep -v -E '^[[:space:]]*//' "$gm" | grep -o -E 'github\.com/nlink-jp/mcptool v[^[:space:]]+' | awk '{print $2}' | head -1 || true)
  if [ -n "$ver" ] && mcp_version_below "$ver" "$floor"; then
    printf 'stale %s\n' "$ver"
  fi
}

# mcp_version_below A B -> status 0 when version A (vX.Y.Z, any suffix after
# the patch ignored) is below B. An unparsable A counts as below: a require
# the check cannot read is not on the floor.
mcp_version_below() {
  local a="${1#v}" b="${2#v}" i x y
  local -a av bv
  IFS=. read -r -a av <<< "${a%%[-+]*}"
  IFS=. read -r -a bv <<< "${b%%[-+]*}"
  for i in 0 1 2; do
    x="${av[$i]:-}" y="${bv[$i]:-0}"
    [[ "$x" =~ ^[0-9]+$ ]] || return 0
    if [ "$x" -lt "$y" ]; then return 0; fi
    if [ "$x" -gt "$y" ]; then return 1; fi
  done
  case "$a" in
    *-*) return 0 ;;  # equal numbers with a pre-release suffix: below the release
  esac
  return 1
}

# mcp_handshake_spellings REPO -> "path:line:text" (path relative to REPO) for
# each quoted `initialize` or `server/discover` in what ADR-030 §6 reads: the
# tracked Go files other than _test.go, shell scripts, Python files and
# Makefiles, outside vendor/ and third_party/. Submodules are their own
# repositories and are read on their own.
mcp_handshake_spellings() {
  git -C "$1" -c core.quotePath=false grep -n -I -E "(\"|'|\\\\\")(initialize|server/discover)(\\\\\"|\"|')" -- \
    '*.go' '*.sh' '*.py' '*Makefile' '*.mk' \
    ':(exclude)*_test.go' ':(exclude)vendor/*' ':(exclude)*/vendor/*' \
    ':(exclude)third_party/*' ':(exclude)*/third_party/*' 2>/dev/null || true
}

# mcp_toolserver_builders REPO -> each tracked Go file other than _test.go
# (path relative to REPO), outside vendor/, that imports nlink-jp/mcp/server
# and calls its New: a server built on the protocol module directly rather
# than through the conventions module, where a copy of the decoder, the
# error type or the job manager would have a place again (ADR-031 §6). The
# package's name is the import's alias, or server; a dot import is read as
# a bare New.
mcp_toolserver_builders() {
  local f line name pat files
  files=$(git -C "$1" -c core.quotePath=false grep -l -I -F '"github.com/nlink-jp/mcp/server"' -- \
    '*.go' ':(exclude)*_test.go' ':(exclude)vendor/*' ':(exclude)*/vendor/*' 2>/dev/null) || survived $? "searching $1"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    line=$(grep -m1 -E '"github\.com/nlink-jp/mcp/server"' "$1/$f" || true)
    name=$(printf '%s' "$line" | sed -E 's/^[[:space:]]*(import[[:space:]]+)?//; s/[[:space:]]*"github\.com\/nlink-jp\/mcp\/server".*$//')
    case "$name" in
      _) continue ;;
      "") name=server ;;
    esac
    if [ "$name" = . ]; then
      pat='(^|[^A-Za-z0-9_.])New\('
    else
      pat="(^|[^A-Za-z0-9_.])$name\\.New\\("
    fi
    if grep -qE "$pat" "$1/$f"; then printf '%s\n' "$f"; fi
  done <<< "$files"
}

# mcp_trim TEXT -> TEXT without leading and trailing white space.
mcp_trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

# mcp_exempt SPELLING -> true when "path:line:text" (path relative to the org
# root) is named in ADR-030 §6.
mcp_exempt() {
  local path="${1%%:*}" rest text e
  rest="${1#*:}"
  text=$(mcp_trim "${rest#*:}") || survived $? "reading $path"
  for e in "${MCP_EXEMPT_FILES[@]}"; do
    [ "$path" = "$e" ] && return 0
  done
  for e in ${MCP_EXEMPT_LINES[@]+"${MCP_EXEMPT_LINES[@]}"}; do
    [ "$path" = "${e%%$'\t'*}" ] && [ "$text" = "${e#*$'\t'}" ] && return 0
  done
  return 1
}

# mcp_stale_names SPELLINGS READ -> each name of ADR-030 §6 that no spelling in
# SPELLINGS (lines of "path:line:text", paths relative to the org root) uses
# any more; a line name is printed as "path: text". Only names inside the
# repositories in READ (paths relative to the org root, one per line) are
# judged: a repository that was not read says nothing about its names.
mcp_name_read() {
  local r
  while IFS= read -r r; do
    [ -n "$r" ] || continue
    case "$1" in "$r"/*) return 0 ;; esac
  done <<< "$2"
  return 1
}
mcp_stale_names() {
  local all="$1" read="$2" e path text line used
  for e in "${MCP_EXEMPT_FILES[@]}"; do
    mcp_name_read "$e" "$read" || continue
    case $'\n'"$all" in
      *$'\n'"$e:"*) ;;
      *) printf '%s\n' "$e" ;;
    esac
  done
  for e in ${MCP_EXEMPT_LINES[@]+"${MCP_EXEMPT_LINES[@]}"}; do
    path="${e%%$'\t'*}" text="${e#*$'\t'}" used=0
    mcp_name_read "$path" "$read" || continue
    while IFS= read -r line; do
      [ "${line%%:*}" = "$path" ] || continue
      line="${line#*:}"
      line=$(mcp_trim "${line#*:}") || survived $? "reading $path"
      [ "$line" = "$text" ] && { used=1; break; }
    done <<< "$all"
    [ "$used" -eq 1 ] || printf '%s: %s\n' "$path" "$text"
  done
}

# check_mcp_protocol DEST REPOS — the ADR-030 §6 check over the org root DEST
# and REPOS (absolute paths, one per line, as series_repos prints them).
# Failing adds one to $errors; a check it cannot run adds to $skipped instead.
# Call it plainly: on the left of || nothing in it would stop on an error.
check_mcp_protocol() {
  local dest="$1" repos="$2" mcpdir latest series gm cdir cname kind what
  local err=0 count=0 tcount=0 spell="" read="" hand=0 built=0 r rel s n found
  echo "==> MCP protocol module (nlink-jp/mcp, ADR-030 §6)"
  mcpdir="$dest/lib-series/mcp"
  if [ ! -e "$mcpdir/.git" ]; then  # a submodule's .git is a file
    echo "    $WARN lib-series/mcp not found locally — NOT checked"
    skipped=$((skipped + 1))
    return 0
  fi
  latest=$(mcp_latest_tag "$mcpdir") || survived $? "reading the tags of $mcpdir"
  if [ -z "$latest" ]; then
    echo "    $WARN lib-series/mcp has no version tag — NOT checked"
    skipped=$((skipped + 1))
    return 0
  fi
  for series in "${SERIES[@]}"; do
    for gm in "$dest/$series"/*/go.mod; do
      [ -f "$gm" ] || continue
      cdir="${gm%/*}"
      [ "$cdir" = "$mcpdir" ] && continue
      cname="${cdir#"$dest"/}"
      grep -v -E '^[[:space:]]*//' "$gm" | grep -E 'github\.com/nlink-jp/mcp v' >/dev/null && count=$((count + 1))
      found=$(mcp_require_findings "$gm" "$MCP_FLOOR") || survived $? "reading $gm"
      while read -r kind what; do
        case "$kind" in
          stale)
            echo "    $FAIL $cname requires nlink-jp/mcp $what, below the floor $MCP_FLOOR (ADR-031 §3)"
            err=1 ;;
          third-party)
            echo "    $FAIL $cname requires $what (the MCP protocol comes from github.com/nlink-jp/mcp)"
            err=1 ;;
        esac
      done <<< "$found"
      grep -v -E '^[[:space:]]*//' "$gm" | grep -E 'github\.com/nlink-jp/mcptool v' >/dev/null && tcount=$((tcount + 1))
      found=$(mcptool_require_findings "$gm" "$MCPTOOL_FLOOR") || survived $? "reading $gm"
      while read -r kind what; do
        [ "$kind" = stale ] || continue
        echo "    $FAIL $cname requires nlink-jp/mcptool $what, below the floor $MCPTOOL_FLOOR (ADR-031 §3)"
        err=1
      done <<< "$found"
      found=$(mcptool_workdir_findings "$gm" "$MCPTOOL_WORKDIR_FLOOR") || survived $? "reading $cdir"
      while read -r kind what; do
        [ "$kind" = stale ] || continue
        echo "    $FAIL $cname takes work_dir (imports mcptool/workdir) and requires nlink-jp/mcptool $what, below $MCPTOOL_WORKDIR_FLOOR (ADR-031 §3)"
        err=1
      done <<< "$found"
    done
  done
  while IFS= read -r r; do
    [ -n "$r" ] && [ "$r" != "$mcpdir" ] || continue
    rel="${r#"$dest"/}"
    read="$read$rel"$'\n'
    found=$(mcp_handshake_spellings "$r") || survived $? "searching $r"
    while IFS= read -r s; do
      [ -n "$s" ] || continue
      spell="$spell$rel/$s"$'\n'
    done <<< "$found"
    # The conventions module is the one place that builds a ToolServer.
    [ "$r" = "$dest/lib-series/mcptool" ] && continue
    found=$(mcp_toolserver_builders "$r") || survived $? "searching $r"
    while IFS= read -r s; do
      [ -n "$s" ] || continue
      if [ "$built" -eq 0 ]; then
        echo "    $FAIL a server is built on nlink-jp/mcp's ToolServer outside nlink-jp/mcptool (ADR-031 §6: servers serve through the conventions module):"
        built=1
      fi
      echo "      $rel/$s"
    done <<< "$found"
  done <<< "$repos"
  [ "$built" -eq 0 ] || err=1
  while IFS= read -r s; do
    [ -n "$s" ] || continue
    mcp_exempt "$s" && continue
    if [ "$hand" -eq 0 ]; then
      echo "    $FAIL the handshake is spelled outside nlink-jp/mcp (ADR-030 §6 names the only exceptions):"
      hand=1
    fi
    echo "      $s"
  done <<< "$spell"
  [ "$hand" -eq 0 ] || err=1
  found=$(mcp_stale_names "$spell" "$read") || survived $? "comparing the names of ADR-030 §6"
  while IFS= read -r n; do
    [ -z "$n" ] || echo "    $WARN named in ADR-030 §6 but spells no handshake any more (drop it in the next amendment): $n"
  done <<< "$found"
  if [ "$err" -ne 0 ]; then
    errors=$((errors + 1))
    return 0
  fi
  echo "    $PASS mcp: $count consumer(s) at or above the floor $MCP_FLOOR (newest $latest), no other protocol layer, the handshake spelled only where ADR-030 §6 names it"
  echo "    $PASS mcptool: $tcount consumer(s) at or above the floor $MCPTOOL_FLOOR, those taking work_dir at or above $MCPTOOL_WORKDIR_FLOOR (ADR-031 §3); no server built on the ToolServer outside it (ADR-031 §6)"
}

# --- tap currency --------------------------------------------------------------
# A release is not delivered until the tap points at it: `brew upgrade` reads the
# formula, so a formula left on the previous version means the release exists and
# nobody receives it. This went unnoticed for two releases of one tool while
# every check was green — check 10 compares the *vendored tap-generation scripts*
# against the templates and never asks what the formula targets. The release
# checklist's `make brew` step is the fix; this is the check that catches a
# release where it was skipped.

# brew_version FILE -> the release a formula or cask points at, without the "v".
# A cask states `version "X.Y.Z"` and interpolates it into the url; a formula
# carries the tag in the url itself. An unreadable version is reported by the
# caller rather than treated as a match — silence here would hide the drift the
# check exists for.
brew_version() {
  local f="$1" v
  v=$( { grep -oE '^[[:space:]]*version "[0-9]+\.[0-9]+\.[0-9]+"' "$f" 2>/dev/null |
           head -1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+'; } || true)
  if [ -z "$v" ]; then
    v=$( { grep -oE 'releases/download/v?[0-9]+\.[0-9]+\.[0-9]+' "$f" 2>/dev/null |
             head -1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+'; } || true)
  fi
  printf '%s' "$v"
}

# check_tap TAP_DIR — each formula and cask points at its repository's latest
# release; a drift adds one error. Only entries actually compared are counted
# as pointing at their release: a repository with no visible release (renamed,
# private or unreleased) is not drift, and not a match either. With the listing
# unavailable nothing is compared, and it says NOT checked — never OK. (The
# skip is counted once, where the run reports the listing.)
check_tap() {
  local tdir="$1" f tname tver rver terr=0 tcount=0 tnone=0 note=""
  if ! org_repos_ok; then
    echo "    $WARN homebrew-tap: GitHub repository listing unavailable (see above) — NOT checked"
    return 0
  fi
  for f in "$tdir"/Formula/*.rb "$tdir"/Casks/*.rb; do
    [ -f "$f" ] || continue
    tname=$(basename "$f" .rb)
    tver=$(brew_version "$f")
    if [ -z "$tver" ]; then
      echo "    $FAIL homebrew-tap: cannot read the version out of $(basename "$(dirname "$f")")/$tname.rb"
      terr=1
      continue
    fi
    rver=$(latest_release "$tname")
    if [ -z "$rver" ]; then
      tnone=$((tnone + 1))
      continue
    fi
    tcount=$((tcount + 1))
    if [ "$tver" != "${rver#v}" ]; then
      echo "    $FAIL homebrew-tap: $tname points at $tver, latest release is $rver"
      echo "         run 'make brew' in that repo (CONVENTIONS.md §Release Checklist step 8)"
      terr=1
    fi
  done
  if [ "$terr" -eq 0 ]; then
    [ "$tnone" -eq 0 ] || note=" ($tnone with no visible release, not compared)"
    echo "    $PASS homebrew-tap: $tcount entr(ies) point at their latest release$note"
  else
    errors=$((errors + 1))
  fi
}

# --- published binaries ----------------------------------------------------------
# The vulnerability gate (check 20) judges a tree with the Go installed today. A
# release built with an older Go keeps that Go's advisories, and nothing here saw
# it: 53 tools were in that state on 2026-12-31 while every check was green.
# scripts/published-vulns.py reads the release assets themselves.

# check_published SCANNER [ARG...] — a finding with a fix fails: the fix reaches
# nobody until the tool is released again. One without a fix is reported. What
# was not examined, or a scanner that ended early, leaves the run INCOMPLETE.
check_published() {
  local out rc=0 word rest bad=0 unread=0 count=""
  out=$("$@" 2>&1) || rc=$?
  survived "$rc" "scanning the published binaries"
  while read -r word rest; do
    case "$word" in
      FAIL) echo "    $FAIL $rest"; bad=1 ;;
      NOTE) echo "    $WARN $rest" ;;
      SKIP) echo "    $WARN $rest — NOT checked"; unread=1 ;;
      OK) count="$rest" ;;
      "") ;;
      *) echo "    $WARN $word $rest" ;;
    esac
  done <<< "$out"
  if [ "$rc" -ne 0 ] || { [ -z "$count" ] && [ "$unread" -eq 0 ]; }; then
    echo "    $WARN published binaries: the scan ended early (status $rc) — NOT checked"
    unread=1
  fi
  if [ "$bad" -eq 1 ]; then
    echo "         release these again, built with the fixed Go or module (CONVENTIONS.md §Release Checklist)"
    errors=$((errors + 1))
  fi
  if [ "$unread" -eq 1 ]; then
    skipped=$((skipped + 1))
  elif [ "$bad" -eq 0 ]; then
    set -- $count
    echo "    $PASS published binaries: $1 Go binaries in $2 archives of $3 repositories, no known vulnerability with a fix"
  fi
}

# --- Makefile build-output resolution ---------------------------------------
# The convention is that `make build` writes into dist/. What matters is the
# resolved *value* of the output path, not the variable name used to spell it:
# `BIN_DIR := dist` is perfectly conventional. These helpers resolve the
# directory a Makefile actually builds into, so the check can compare values.

# makefile_var MAKEFILE VAR -> value of the last assignment to VAR.
# Handles `VAR = v`, `VAR := v`, `VAR ?= v`, `VAR += v` at the start of a line,
# plus the `$(eval VAR := v)` form used inside some recipes. Trailing comments
# and whitespace are stripped.
makefile_var() {
  local mf="$1" var="$2"
  sed -nE \
    -e "s/^[[:space:]]*${var}[[:space:]]*[:?+]?=[[:space:]]*([^#]*).*\$/\1/p" \
    -e "s/.*\\\$\\(eval[[:space:]]+${var}[[:space:]]*[:?+]?=[[:space:]]*(.*)\\).*/\1/p" \
    "$mf" 2>/dev/null | tail -1 | sed -E 's/[[:space:]]+$//'
}

# makefile_expand MAKEFILE STRING -> STRING with $(VAR) references expanded
# from the Makefile's own assignments. Stops at the first reference it cannot
# resolve (an unassigned variable, or a function call such as $(word ...)),
# leaving it literal for the caller to notice.
makefile_expand() {
  local mf="$1" s="$2" var val pat i
  for i in 1 2 3 4 5 6 7 8; do
    case "$s" in *'$('*) ;; *) break ;; esac
    var="${s#*"\$("}"
    var="${var%%)*}"
    case "$var" in ''|*[^A-Za-z0-9_]*) break ;; esac
    val=$(makefile_var "$mf" "$var")
    [ -n "$val" ] || break
    # The pattern must come from a variable: an inline ${s//\$($var)/$val}
    # silently fails to substitute in bash. Do not "simplify" this.
    pat="\$($var)"
    s="${s//"$pat"/$val}"
  done
  printf '%s' "$s"
}

# makefile_build_dirs MAKEFILE -> one line per `go build ... -o TARGET` recipe,
# holding the directory that target resolves to:
#   dist       conventional
#   .          the project root
#   ?          could not be resolved — the caller must not guess
makefile_build_dirs() {
  local mf="$1" line target dir prefix had_var
  while IFS= read -r line; do
    # Cheap pre-filter, then confirm on the expanded line so that builds routed
    # through a variable (GO_BUILD := go build ...) are seen too.
    case "$line" in *-o*) ;; *) continue ;; esac
    printf '%s\n' "$(makefile_expand "$mf" "$line")" \
      | grep -qE 'go[[:space:]]+build' || continue

    # The target is taken from the raw line (so expanded flag values can never
    # be mistaken for it) and only then resolved.
    target=$(printf '%s\n' "$line" \
      | awk '{for (i=1;i<NF;i++) if ($i=="-o") {print $(i+1); exit}}')
    [ -n "$target" ] || continue
    [ "$target" = "/dev/null" ] && continue   # discard build, not an artifact

    target=$(makefile_expand "$mf" "$target")
    had_var=0
    case "$target" in *'$('*) had_var=1 ;; esac
    prefix="${target%%"\$("*}"                # text before the first $( , if any
    case "$prefix" in
      */*) dir="${prefix%/*}"
           dir="${dir#./}"
           dir="${dir%/}"
           [ -n "$dir" ] || dir="." ;;
      *)   if [ "$had_var" -eq 1 ]; then dir="?"; else dir="."; fi ;;
    esac
    # A shell variable in the path (release staging dirs use $$stagedir) is not
    # resolvable from the Makefile alone.
    case "$dir" in *'$'*) dir="?" ;; esac
    printf '%s\n' "$dir"
  done < "$mf"
}

# --- fetching ------------------------------------------------------------------
# Checks 1 and 14 compare each repository with its origin, so every one of them
# is fetched first. Fetched one at a time inside the checks, that was 116 network
# round trips and about a minute — over a third of the whole run, measured
# 2026-09-23 — so they are fetched up front, FETCH_JOBS at a time.
#
# Each fetch writes its own repository and nothing else (--no-recurse-submodules).
# By default a fetch in an umbrella also fetches every submodule whose recorded
# commit moved; run beside that submodule's own fetch, it would write one
# repository from two processes at once. Every submodule is in the list anyway.
FETCH_JOBS=8

# series_repos DEST SERIES... — the repositories checks 1 and 14 read origin/main
# of: each series umbrella that is cloned, then its submodules. One per line,
# spelled under DEST as the checks spell them — foreach's $toplevel is the
# physical path, and differs wherever DEST runs through a symlink.
series_repos() {
  local dest="$1" series sub subs
  shift
  for series in "$@"; do
    [ -d "$dest/$series/.git" ] || continue
    echo "$dest/$series"
    subs=$(git -C "$dest/$series" submodule foreach --quiet 'echo "$displaypath"' 2>/dev/null) || survived $? "listing the submodules of $series"
    while IFS= read -r sub; do
      [ -n "$sub" ] || continue
      echo "$dest/$series/$sub"
    done <<< "$subs"
  done
}

# fetch_one — what fetch_all runs for each repository: `sh -c "$fetch_one" _ DIR`.
# A failed fetch prints DIR. Silent, it left the checks comparing against the
# origin/main of the last fetch that worked — a stale ref that can read as in
# sync. An empty or missing DIR does nothing — GNU xargs runs the command once,
# with no argument, on empty input (macOS xargs does not) — because `git -C ""`
# would fetch in the caller's working directory instead.
fetch_one='[ -n "$1" ] || exit 0; git -C "$1" fetch --quiet --no-recurse-submodules origin >/dev/null 2>&1 || printf "%s\n" "$1"'

# fetch_all JOBS — fetch origin in each repository named on stdin, JOBS at a
# time; prints the repositories that could not be fetched, one per line.
fetch_all() {
  tr '\n' '\0' | xargs -0 -n 1 -P "$1" sh -c "$fetch_one" _
}

# fetch_failed DIR — true when this run's fetch_all could not fetch DIR.
fetch_failed_list=""
fetch_failed() {
  [ -n "$fetch_failed_list" ] || return 1
  listed "$1" "$fetch_failed_list"
}

# origin_ref DIR REF... -> the commit of the first REF that exists in DIR;
# empty when none does. `git rev-parse` without --verify echoes a missing
# ref's name to stdout and exits 128: check 14 read "origin/main" followed by
# its own fallback as the latest commit, and check 1's assignment ended the
# whole run under `set -e`.
origin_ref() {
  local dir="$1" ref
  shift
  for ref in "$@"; do
    git -C "$dir" rev-parse --verify --quiet "$ref^{commit}" 2>/dev/null && return 0
  done
  return 0
}

# series_submodules — the current series' submodules, one per line, exactly as
# `git submodule foreach` printed them in check_series; empty when there are none.
series_submodules=""

check_series() {
  local series="$1"
  local dir="$2"

  echo "==> $series"

  # Every loop below walks the same list. `git submodule foreach` runs a process
  # per submodule (0.3 s for util-series) and was called 16 times per series, so
  # it runs once here. When it fails the submodules it did not name go
  # unexamined, so the series is not fully checked.
  local rc=0 found
  series_submodules=$(git -C "$dir" submodule foreach --quiet 'echo "        $displaypath"') || rc=$?
  survived "$rc" "listing the submodules of $series"
  if [ "$rc" -ne 0 ]; then
    echo "    $WARN submodules: \`git submodule foreach\` failed — those it did not list are NOT checked"
    skipped=$((skipped + 1))
  fi

  # 1. Remote sync (origin was fetched up front by fetch_all). Not compared
  #    when that fetch failed or there is no remote branch: the ref is stale
  #    or absent, and either verdict would be a guess.
  local_sha=$(git -C "$dir" rev-parse HEAD)
  remote_sha=$(origin_ref "$dir" origin/main origin/master)
  if fetch_failed "$dir"; then
    echo "    $WARN remote: could not fetch origin — NOT checked"
    skipped=$((skipped + 1))
  elif [ -z "$remote_sha" ]; then
    echo "    $WARN remote: no origin/main or origin/master — NOT checked"
    skipped=$((skipped + 1))
  elif [ "$local_sha" = "$remote_sha" ]; then
    echo "    $PASS remote: in sync"
  else
    echo "    $FAIL remote: local diverged from origin"
    errors=$((errors + 1))
  fi

  # 2. Clean working tree
  dirty=$(git -C "$dir" status --porcelain)
  if [ -z "$dirty" ]; then
    echo "    $PASS working tree: clean"
  else
    echo "    $FAIL working tree: dirty"
    git -C "$dir" status --short | sed 's/^/        /'
    errors=$((errors + 1))
  fi

  # 3. .gitignore excludes .claude/settings.local.json
  if grep -qE "^\.claude/settings\.local\.json$|^\.claude/$" "$dir/.gitignore" 2>/dev/null; then
    echo "    $PASS .gitignore: .claude/settings.local.json excluded"
  else
    echo "    $FAIL .gitignore: missing .claude/settings.local.json"
    errors=$((errors + 1))
  fi

  # 4. No .claude/settings.local.json tracked in git
  if git -C "$dir" ls-files --error-unmatch ".claude/settings.local.json" &>/dev/null; then
    echo "    $FAIL tracked: .claude/settings.local.json is in git index"
    errors=$((errors + 1))
  else
    echo "    $PASS tracked: no .claude/settings.local.json in git index"
  fi

  # 5. CLAUDE.md exists
  if [ -f "$dir/CLAUDE.md" ]; then
    echo "    $PASS CLAUDE.md: present"
  else
    echo "    $FAIL CLAUDE.md: missing"
    errors=$((errors + 1))
  fi

  # 5b. Umbrella standard file set (ADR-005): README.md and AGENTS.md
  local f
  for f in README.md AGENTS.md; do
    if [ -f "$dir/$f" ]; then
      echo "    $PASS $f: present"
    else
      echo "    $FAIL $f: missing (ADR-005 umbrella standard)"
      errors=$((errors + 1))
    fi
  done

  # 5c. Every submodule has a catalog row in README.md (ADR-005).
  # The README is the umbrella's only catalog surface; a submodule absent
  # from it is invisible to anyone browsing the series.
  if [ -f "$dir/.gitmodules" ] && [ -f "$dir/README.md" ]; then
    local missing=""
    while IFS= read -r subpath; do
      [ -n "$subpath" ] || continue
      subpath="${subpath#        }"
      name=$(basename "$subpath")
      grep -q "github.com/nlink-jp/$name" "$dir/README.md" || missing="$missing $name"
    done <<< "$series_submodules"
    if [ -z "$missing" ]; then
      echo "    $PASS README.md: every submodule cataloged"
    else
      echo "    $FAIL README.md: no catalog row for:$missing"
      errors=$((errors + 1))
    fi
  fi

  # 5d. Submodule URLs are HTTPS (SSH fails on machines without key auth)
  if [ -f "$dir/.gitmodules" ]; then
    local non_https
    non_https=$(git config -f "$dir/.gitmodules" --get-regexp '^submodule\..*\.url$' \
      | awk '{print $2}' | grep -v '^https://' || true)
    if [ -z "$non_https" ]; then
      echo "    $PASS .gitmodules: all URLs HTTPS"
    else
      echo "    $FAIL .gitmodules: non-HTTPS URL(s): $(echo $non_https | tr '\n' ' ')"
      errors=$((errors + 1))
    fi
  fi

  # 5e. No archived repository is registered in an active series umbrella.
  # Archived repos are read-only, so every org-wide sweep that walks one does
  # work that can never be committed — and a local scan cannot tell it is dead,
  # because the only authority is GitHub. They belong in nlink-jp/archive-series,
  # whose directory layout makes "is this alive, and what was it?" answerable
  # from the filesystem. This is the inverse of the skip in check 10: name the
  # misfiling rather than work around it. Silent when the listing is
  # unavailable; the run reports that once, as not checked.
  if [ -f "$dir/.gitmodules" ]; then
    load_org_repos
    if [ -n "$archived_list" ]; then
      local misfiled=""
      while IFS= read -r subpath; do
        [ -n "$subpath" ] || continue
        subpath="${subpath#        }"
        name=$(basename "$subpath")
        if listed "$name" "$archived_list"; then
          misfiled="$misfiled $name"
        fi
      done <<< "$series_submodules"
      if [ -z "$misfiled" ]; then
        echo "    $PASS no archived repository registered here"
      else
        echo "    $FAIL archived repo(s) still registered:$misfiled"
        echo "         move them to nlink-jp/archive-series — see its README,"
        echo "         \"Adding a newly archived project\""
        errors=$((errors + 1))
      fi
    fi
  fi

  # 6. Submodule build conventions
  if [ -f "$dir/.gitmodules" ]; then
    while IFS= read -r subpath; do
      [ -n "$subpath" ] || continue
      subpath="${subpath#        }"
      subdir="$dir/$subpath"
      name=$(basename "$subpath")
      makefile="$subdir/Makefile"
      gitignore="$subdir/.gitignore"

      if [ -f "$makefile" ]; then
        # Check: make build must output to dist/. Compared on the resolved
        # value, so any variable name is fine (BIN_DIR := dist passes).
        found=$(makefile_build_dirs "$makefile") || survived $? "reading $makefile"
        while IFS= read -r outdir; do
          case "$outdir" in
            '')          continue ;;
            dist|dist/*) continue ;;   # conventional
            '?')         continue ;;   # unresolvable — don't guess
            .) echo "    $FAIL $name: make build outputs to project root (must use dist/)" ;;
            *) echo "    $FAIL $name: make build outputs to $outdir/ (must use dist/)" ;;
          esac
          errors=$((errors + 1))
          break
        done <<< "$found"
      fi

      if [ -f "$gitignore" ]; then
        # Check: bare binary name in .gitignore (no leading /)
        if grep -qxF "$name" "$gitignore" 2>/dev/null; then
          echo "    $FAIL $name: .gitignore has bare '$name' (may exclude cmd/$name/)"
          errors=$((errors + 1))
        fi
        # Check: dist/ must be excluded
        if [ -f "$makefile" ] && grep -q 'dist/' "$makefile" 2>/dev/null; then
          if ! grep -qE '^/?dist/?$' "$gitignore" 2>/dev/null; then
            echo "    $FAIL $name: .gitignore missing 'dist/'"
            errors=$((errors + 1))
          fi
        fi
      fi
    done <<< "$series_submodules"
  fi

  # 7. Scan for likely secrets in tracked files
  if [ -f "$dir/.gitmodules" ]; then
    while IFS= read -r subpath; do
      [ -n "$subpath" ] || continue
      subpath="${subpath#        }"
      subdir="$dir/$subpath"
      name=$(basename "$subpath")

      # Scan tracked files for common secret patterns
      secret_hits=$(git -C "$subdir" grep -lE \
        '\.iam\.gserviceaccount\.com|xoxb-[0-9]|xoxp-[0-9]|sk-ant-|AKIA[A-Z0-9]{16}' \
        HEAD -- '*.yaml' '*.yml' '*.json' '*.toml' '*.env' '*.sh' 2>/dev/null \
        | grep -v 'example\|template\|test\|README\|CHANGELOG\|\.md$' || true)
      if [ -n "$secret_hits" ]; then
        echo "    $FAIL $name: possible secrets in tracked files:"
        echo "$secret_hits" | sed 's/^/            /'
        errors=$((errors + 1))
      fi
    done <<< "$series_submodules"
  fi

  # 8. go.mod must not contain local replace directives (leaks local paths)
  if [ -f "$dir/.gitmodules" ]; then
    while IFS= read -r subpath; do
      [ -n "$subpath" ] || continue
      subpath="${subpath#        }"
      subdir="$dir/$subpath"
      name=$(basename "$subpath")

      replace_hits=$(git -C "$subdir" grep -n 'replace.*=>.*/' \
        HEAD -- 'go.mod' '**/go.mod' 2>/dev/null \
        | grep -v '// local-dev-only' || true)
      if [ -n "$replace_hits" ]; then
        echo "    $FAIL $name: go.mod contains local replace (leaks local paths):"
        echo "$replace_hits" | sed 's/^/            /'
        errors=$((errors + 1))
      fi
    done <<< "$series_submodules"
  fi

  # 9. .gitmodules must use HTTPS URLs (not SSH)
  #    (was check 8 before go.mod replace check was added)
  if [ -f "$dir/.gitmodules" ]; then
    if grep -q 'git@github.com' "$dir/.gitmodules" 2>/dev/null; then
      echo "    $FAIL .gitmodules: SSH URLs found (must use https://github.com/)"
      grep 'git@' "$dir/.gitmodules" | sed 's/^/        /'
      errors=$((errors + 1))
    fi
  fi

  # 10. Vendored Homebrew tap-generation assets match canonical
  #     (.github/templates). Only the tap-generation files are checked; the
  #     signing scripts (codesign/notarize) intentionally diverge in some GUI
  #     repos, so they are not sync-checked here.
  if [ -f "$dir/.gitmodules" ] && [ -d "$DEST/.github/templates" ]; then
    tpl="$DEST/.github/templates"
    while IFS= read -r subpath; do
      [ -n "$subpath" ] || continue
      subpath="${subpath#        }"
      subdir="$dir/$subpath"
      name=$(basename "$subpath")
      # Archived repos are read-only and can never take a template update.
      if is_archived "$name" "$dir"; then
        continue
      fi
      for f in gen-brew.sh formula.rb.tmpl cask.rb.tmpl release-brew.mk notarize-darwin-app.sh notarize-darwin.sh verify-app-zip.sh verify-build-paths.py; do
        vend="$subdir/scripts/$f"
        [ -f "$vend" ] || continue
        if ! cmp -s "$vend" "$tpl/$f"; then
          echo "    $FAIL $name: vendored scripts/$f drifted from .github/templates/$f"
          errors=$((errors + 1))
        fi
      done
      # slack-router keeps its release tooling in build-tools/ (its scripts/
      # directory is part of the shipped bundle); check the canonicals kept
      # there too so that layout is not a silent drift gap.
      for f in notarize-darwin.sh notarize-darwin-app.sh verify-build-paths.py; do
        vend="$subdir/build-tools/$f"
        [ -f "$vend" ] || continue
        if ! cmp -s "$vend" "$tpl/$f"; then
          echo "    $FAIL $name: vendored build-tools/$f drifted from .github/templates/$f"
          errors=$((errors + 1))
        fi
      done
    done <<< "$series_submodules"
  fi

  # 10b. Vendored skill validator matches canonical (.github/templates).
  #      Skill repos copy-maintain tests/validate-skill.sh (ADR-006) so a
  #      standalone clone stays self-contained; this check is what makes the
  #      copies safe — drift fails the org check instead of rotting silently.
  #      Repo-specific tests hang off the Makefile check target and are not
  #      sync-checked.
  if [ -f "$dir/.gitmodules" ] && [ -f "$DEST/.github/templates/validate-skill.sh" ]; then
    while IFS= read -r subpath; do
      [ -n "$subpath" ] || continue
      subpath="${subpath#        }"
      subdir="$dir/$subpath"
      name=$(basename "$subpath")
      vend="$subdir/tests/validate-skill.sh"
      [ -f "$vend" ] || continue
      if ! cmp -s "$vend" "$DEST/.github/templates/validate-skill.sh"; then
        echo "    $FAIL $name: tests/validate-skill.sh drifted from .github/templates/validate-skill.sh (ADR-006)"
        errors=$((errors + 1))
      fi
    done <<< "$series_submodules"
  fi

  # 11. Tracked files must not carry this machine's home directory
  #     accounts is built with a read loop, not mapfile: macOS ships bash 3.2
  #     and mapfile is a bash 4 builtin.
  accounts=()
  found=$(local_accounts) || survived $? "reading this machine's account names"
  while IFS= read -r acct; do
    [ -n "$acct" ] && accounts+=("$acct")
  done <<< "$found"

  if [ -f "$dir/.gitmodules" ] && [ "${#accounts[@]}" -gt 0 ]; then
    while IFS= read -r subpath; do
      [ -n "$subpath" ] || continue
      subpath="${subpath#        }"
      subdir="$dir/$subpath"
      name=$(basename "$subpath")

      # -I skips binaries.
      home_hits=$(git -C "$subdir" grep -nI -E '/(Users|home)/' HEAD 2>/dev/null \
        | home_path_leaks "${accounts[@]}" | head -20 || true)
      if [ -n "$home_hits" ]; then
        echo "    $FAIL $name: tracked files contain this machine's home directory:"
        echo "$home_hits" | sed 's/^/            /'
        errors=$((errors + 1))
      fi
    done <<< "$series_submodules"
  fi

  # 12. A shipped tool's README must not say it has not shipped.
  #     Nothing in the release procedure reads README prose, so a status
  #     written at scaffold time survives every release that disproves it.
  if [ -f "$dir/.gitmodules" ]; then
    while IFS= read -r subpath; do
      [ -n "$subpath" ] || continue
      subpath="${subpath#        }"
      subdir="$dir/$subpath"
      name=$(basename "$subpath")

      has_release "$name" || continue
      for readme in README.md README.ja.md; do
        [ -f "$subdir/$readme" ] || continue
        claim=$(unreleased_claims < "$subdir/$readme" | head -3)
        if [ -n "$claim" ]; then
          echo "    $FAIL $name: $readme calls a released tool unreleased:"
          echo "$claim" | sed 's/^/            /'
          errors=$((errors + 1))
        fi
      done
    done <<< "$series_submodules"
  fi

  # 12b. A Swift app's cask states the macOS floor its package declares.
  #      Silent when the tap is not cloned beside the series: the casks live
  #      there, and this script is otherwise usable without it.
  if [ -f "$dir/.gitmodules" ] && [ -d "$DEST/homebrew-tap/Casks" ]; then
    while IFS= read -r subpath; do
      [ -n "$subpath" ] || continue
      subpath="${subpath#        }"
      subdir="$dir/$subpath"
      name=$(basename "$subpath")
      [ -f "$subdir/Package.swift" ] || continue
      cask="$DEST/homebrew-tap/Casks/$name.rb"
      [ -f "$cask" ] || continue

      major=$(package_macos_major "$subdir/Package.swift")
      [ -n "$major" ] || continue
      want=$(macos_symbol_for "$major")
      got=$(cask_macos_floor "$cask")
      if [ -z "$want" ]; then
        echo "    $FAIL $name: Package.swift targets macOS $major, which check-org.sh has no Homebrew symbol for"
        echo "         add it to macos_symbol_for (brew ruby -e 'puts MacOSVersion::SYMBOLS')"
        errors=$((errors + 1))
      elif [ "$got" != "$want" ]; then
        echo "    $FAIL $name: cask says 'depends_on macos: ${got:-<nothing>}', Package.swift says macOS $major ($want)"
        echo "         set BREW_MACOS_FLOOR := $want in its Makefile; the template default is :big_sur"
        errors=$((errors + 1))
      fi
    done <<< "$series_submodules"
  fi

  # 13. Language mirrors (CONVENTIONS.md §Documentation structure)
  echo "    language mirrors:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }"
    name=$(basename "$subpath")
    problems=$(mirror_problems "$dir/$subpath")
    if [ -z "$problems" ]; then
      continue
    fi
    missing=$(printf '%s\n' "$problems" | grep -v '^WARN ' || true)
    layout=$(printf '%s\n' "$problems" | grep '^WARN ' | sed 's/^WARN //' || true)
    if [ -n "$missing" ]; then
      echo "        $FAIL $name:"
      printf '%s\n' "$missing" | sed 's/^/            /'
      errors=$((errors + 1))
    fi
    if [ -n "$layout" ]; then
      echo "        $WARN $name: $(printf '%s\n' "$layout" | wc -l | tr -d ' ') document(s) outside docs/en and docs/ja"
      printf '%s\n' "$layout" | sed 's/^/            /'
      skipped=$((skipped + 1))
    fi
  done <<< "$series_submodules"

  # 16. A GUI that bundles a CLI ships the CLI's current release. Whether it
  #     pins one at all needs no network, so that half runs without gh.
  echo "    bundled CLI:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }"
    name=$(basename "$subpath")
    ref=$(bundled_cli_pin "$dir/$subpath/Makefile")
    [ -n "$ref" ] || continue
    bcli="${ref%% *}"; bpin="${ref#* }"
    if [ "$bpin" = "-" ]; then
      echo "        $FAIL $name: bundles $bcli but does not pin it (set CLI_VERSION; see image-forge-gui)"
      errors=$((errors + 1))
      continue
    fi
    # Empty when the listing is unavailable (reported once, as not checked)
    # or the CLI has no release: nothing to compare the pin with.
    brel=$(latest_release "$bcli")
    [ -n "$brel" ] || continue
    if [ "$bpin" != "$brel" ]; then
      echo "        $FAIL $name: bundles $bcli $bpin, but $bcli $brel is released"
      echo "             bump CLI_VERSION, rebuild with the release CLI and release $name —"
      echo "             its users cannot get the CLI fix any other way"
      errors=$((errors + 1))
    fi
  done <<< "$series_submodules"

  # 15. The release gate fails closed (see open_release_gate above).
  echo "    release gate:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }"
    name=$(basename "$subpath")
    why=$(open_release_gate "$dir/$subpath/Makefile")
    if [ -n "$why" ]; then
      echo "        $FAIL $name: $why"
      echo "             run .github/scripts/close-verify-release-gate.py --apply on its Makefile,"
      echo "             then .github/scripts/exercise-release-gate.sh to prove it"
      errors=$((errors + 1))
    fi
  done <<< "$series_submodules"

  # 17. Linux archives carry no macOS metadata (see linux_tar_metadata above).
  echo "    linux archive metadata:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }"
    name=$(basename "$subpath")
    is_archived "$name" "$dir" && continue
    why=$(linux_tar_metadata "$dir/$subpath/Makefile")
    if [ -n "$why" ]; then
      echo "        $FAIL $name: $why"
      echo "             archive with the template's tar options and copy its"
      echo "             Linux-archive block into verify-release (CONVENTIONS.md §Code Signing),"
      echo "             then .github/scripts/exercise-release-gate.sh to prove it"
      errors=$((errors + 1))
    fi
  done <<< "$series_submodules"

  # 18. A GUI's release gate checks its zip (see missing_app_icon_gate above).
  echo "    app zip gate:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }"
    name=$(basename "$subpath")
    is_archived "$name" "$dir" && continue
    why=$(missing_app_icon_gate "$dir/$subpath/Makefile")
    if [ -n "$why" ]; then
      echo "        $FAIL $name: $why"
      echo "             copy .github/templates/verify-app-zip.sh to scripts/ and call it in verify-release"
      echo "             on the release zip (CONVENTIONS.md §Code Signing → Verifying a release)"
      errors=$((errors + 1))
    fi
  done <<< "$series_submodules"

  # 19. A GUI's release zip is made without macOS metadata (see app_zip_metadata above).
  echo "    app zip metadata:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }"
    name=$(basename "$subpath")
    is_archived "$name" "$dir" && continue
    lines=$(app_zip_metadata "$dir/$subpath/Makefile")
    if [ -n "$lines" ]; then
      echo "        $FAIL $name: ditto zips without --norsrc --noextattr (\"._\" entries break the seal under unzip):"
      printf '%s\n' "$lines" | sed 's/^[[:space:]]*/             /'
      errors=$((errors + 1))
    fi
  done <<< "$series_submodules"

  # 22. A release names no path of the machine that built it (see
  #     missing_build_path_gate above).
  echo "    build paths:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }"
    name=$(basename "$subpath")
    is_archived "$name" "$dir" && continue
    for makefile in "$dir/$subpath/Makefile" "$dir/$subpath/app/Makefile"; do
      why=$(missing_build_path_gate "$makefile")
      [ -n "$why" ] || continue
      echo "        $FAIL $name: $why"
      echo "             copy .github/templates/verify-build-paths.py to scripts/, call it, and build"
      echo "             without paths (CONVENTIONS.md §Build paths in release archives)"
      errors=$((errors + 1))
    done
  done <<< "$series_submodules"

  # 20. A Go release is built past govulncheck (see ungated_release_targets above).
  echo "    vulnerability gate:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }"
    name=$(basename "$subpath")
    is_archived "$name" "$dir" && continue
    found=$(go_makefiles "$dir/$subpath") || survived $? "listing the Makefiles of $name"
    while IFS= read -r makefile; do
      [ -n "$makefile" ] || continue
      why=$(ungated_release_targets "$makefile" | paste -sd' ' -)
      [ -n "$why" ] || continue
      echo "        $FAIL $name: ${makefile#"$dir/$subpath/"} builds a release without running govulncheck: $why"
      echo "             make the target depend on one whose recipe runs \`govulncheck\`"
      echo "             (CONVENTIONS.md §Code Signing → Per-project Makefile integration)"
      errors=$((errors + 1))
    done <<< "$found"
  done <<< "$series_submodules"

  # 21. A Go repository's tracked source is gofmt-clean (see gofmt_drift above).
  echo "    Go formatting:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }"
    name=$(basename "$subpath")
    is_archived "$name" "$dir" && continue
    is_go_repo "$dir/$subpath" || continue
    drift=$(gofmt_drift "$dir/$subpath")
    [ -n "$drift" ] || continue
    echo "        $FAIL $name: $(printf '%s\n' "$drift" | wc -l | tr -d ' ') tracked Go file(s) gofmt would rewrite:"
    printf '%s\n' "$drift" | sed 's/^/             /'
    echo "             run \`go fmt ./...\` in each module of $subpath (never \`gofmt -w .\`)"
    echo "             (CONVENTIONS.md §Scaffold checklist → Repository structure (Go))"
    errors=$((errors + 1))
  done <<< "$series_submodules"

  # 14. Document references resolve (CONVENTIONS.md §Documentation structure)
  echo "    document references:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }"
    name=$(basename "$subpath")
    problems=$(broken_links "$dir/$subpath")
    [ -n "$problems" ] || continue
    count=$(printf '%s\n' "$problems" | wc -l | tr -d ' ')
    echo "        $FAIL $name: $count link(s) point at a path that does not exist"
    printf '%s\n' "$problems" | sed -n '1,8s/^/            /p'
    [ "$count" -le 8 ] && : || echo "            … and $((count - 8)) more"
    errors=$((errors + 1))
  done <<< "$series_submodules"

  # 14. Submodule pointers vs origin/main
  #     (was check 11 before the home-path and release-status checks)
  if [ ! -f "$dir/.gitmodules" ]; then
    return
  fi

  echo "    submodules:"
  while IFS= read -r subpath; do
    [ -n "$subpath" ] || continue
    subpath="${subpath#        }" # strip indent from submodule foreach
    subdir="$dir/$subpath"

    name=$(basename "$subpath")
    # Commit recorded in parent repo
    recorded=$(git -C "$dir" ls-tree HEAD "$subpath" 2>/dev/null | awk '{print $3}')
    # Latest commit on origin/main of submodule (fetched up front by fetch_all)
    latest=$(origin_ref "$subdir" origin/main)

    if fetch_failed "$subdir"; then
      echo "        $WARN $name: could not fetch origin — NOT checked"
      skipped=$((skipped + 1))
    elif [ -z "$latest" ]; then
      echo "        $WARN $name: no origin/main — NOT checked"
      skipped=$((skipped + 1))
    elif [ "$recorded" = "$latest" ]; then
      echo "        $PASS $name: up to date ($recorded)"
    else
      echo "        $FAIL $name: out of sync with origin/main"
      echo "                recorded: $recorded"
      echo "                latest:   $latest"
      errors=$((errors + 1))
    fi
  done <<< "$series_submodules"
}

# knowledge_heading_depth FILE — one line per heading at the wrong depth in a
# knowledge document, "LINE: why". Every document has chapters: every ## is a
# chapter and every entry a ### (AGENTS.md's entry format). The last eight
# files without chapters were given them on 2026-11-19, so a file with no ###
# at all — every entry at ## — fails as one line rather than one per entry.
# A chapter is told from an entry by structure, not by wording: every chapter
# heading is followed directly (blank lines aside) by its first ### entry,
# while an entry's heading is followed by its body. So a ## followed by
# anything but a ### is an entry at the chapter depth — the form of the
# 2026-11-19 breakage, where entries appended as ## made the ### entries added
# after them read as their children. Lines inside a ``` or ~~~ fence are not
# headings.
knowledge_heading_depth() {
  awk '
    !fence && pend && NF {
      if ($0 !~ /^### /) bad[++nb] = pline ": " ptitle
      pend = 0
    }
    /^[ \t]*(```|~~~)/ { fence = !fence; next }
    fence { next }
    /^## / { h2++; pend = 1; pline = FNR; ptitle = $0; next }
    /^### / { h3++; if (!h2 && !pre) pre = FNR }
    END {
      if (pend) bad[++nb] = pline ": " ptitle
      if (h3 == 0) { print "1: no ### entry — the file has no chapters (entries belong at ### under ## chapters)"; exit }
      if (pre) print pre ": ### before the first ## chapter"
      for (i = 1; i <= nb; i++) print bad[i] " — an entry at the chapter depth (not followed by a ### entry)"
    }' "$1"
}

# knowledge_heading_levels FILE — "##:LINE", "###:LINE", ... for each heading
# outside a fence, in order. Every level is listed, so a heading moved to ####
# is reported where it is, not where the sequences next disagree.
knowledge_heading_levels() {
  awk '
    /^[ \t]*(```|~~~)/ { fence = !fence; next }
    fence { next }
    /^#+ / { print $1 ":" FNR }' "$1"
}

# knowledge_mirror_depth JA EN — the first heading whose depth differs between
# a document and its translation (or where one has more headings), or nothing.
knowledge_mirror_depth() {
  local ja en
  ja=$(knowledge_heading_levels "$1") || survived $? "reading $1"
  en=$(knowledge_heading_levels "$2") || survived $? "reading $2"
  printf '%s\n==\n%s\n' "$ja" "$en" | awk '
    $0 == "==" { second = 1; next }
    $0 == "" { next }
    !second { ja[++nj] = $0; next }
    { en[++ne] = $0 }
    END {
      for (i = 1; i <= nj || i <= ne; i++) {
        split(ja[i], j, ":"); split(en[i], e, ":")
        if (j[1] != e[1]) {
          printf "heading %d: ja %s, en %s\n", i,
            (ja[i] == "" ? "none" : j[1] " at line " j[2]),
            (en[i] == "" ? "none" : e[1] " at line " e[2])
          exit
        }
      }
    }'
}

# tests/check-org.test.sh sources this script to exercise the helpers above
# without running the org-wide checks.
if [ "${CHECK_ORG_LIB_ONLY:-}" = "1" ]; then
  return 0 2>/dev/null || exit 0
fi

trap on_exit EXIT

echo "Destination: $DEST"
echo ""

repos=$(series_repos "$DEST" "${SERIES[@]}")
if [ -n "$repos" ]; then
  echo "Fetching $(printf '%s\n' "$repos" | wc -l | tr -d ' ') repositories from origin, $FETCH_JOBS at a time..."
  fetch_failed_list=$(printf '%s\n' "$repos" | fetch_all "$FETCH_JOBS")
  echo ""
fi

# Loaded here, in this shell, so the checks that read it inside $(...) do not
# each list the organization again.
if ! org_repos_ok; then
  echo "==> GitHub repository listing"
  echo "    $WARN $org_repos_state"
  echo "         NOT checked: archived repositories still in an umbrella, READMEs calling a"
  echo "         released tool unreleased, bundled CLI currency, homebrew-tap currency"
  echo ""
  skipped=$((skipped + 1))
fi

for series in "${SERIES[@]}"; do
  begin_section "$series"
  target="$DEST/$series"
  if [ ! -d "$target/.git" ]; then
    echo "==> $series"
    echo "    $WARN not found locally (run clone-all.sh first) — NOT checked"
    echo ""
    skipped=$((skipped + 1))
    continue
  fi
  check_series "$series" "$target"
  echo ""
done

# Standalone knowledge repository (ADR-015). Not part of any series umbrella,
# so the series loop never sees it. What can rot silently: the en/ja document
# sets drifting apart, and a document existing without a catalog row (or vice
# versa). Both are cheap to verify offline.
begin_section "knowledge"
echo "==> knowledge (standalone)"
kdir="$DEST/knowledge"
if [ ! -d "$kdir/.git" ]; then
  echo "    $WARN not found locally (git clone https://github.com/nlink-jp/knowledge) — NOT checked"
  skipped=$((skipped + 1))
else
  kerr=0
  for f in README.md README.ja.md LICENSE; do
    if [ ! -f "$kdir/$f" ]; then
      echo "    $FAIL knowledge: missing $f"
      kerr=1
    fi
  done
  # en/ja mirror: identical basename sets in docs/en and docs/ja.
  en_docs=$(ls "$kdir/docs/en" 2>/dev/null) || survived $? "listing knowledge/docs/en"
  ja_docs=$(ls "$kdir/docs/ja" 2>/dev/null) || survived $? "listing knowledge/docs/ja"
  if [ "$en_docs" != "$ja_docs" ]; then
    echo "    $FAIL knowledge: docs/en and docs/ja file sets differ:"
    while IFS= read -r f; do
      [ -z "$f" ] || listed "$f" "$ja_docs" || echo "      only in docs/en: $f"
    done <<< "$en_docs"
    while IFS= read -r f; do
      [ -z "$f" ] || listed "$f" "$en_docs" || echo "      only in docs/ja: $f"
    done <<< "$ja_docs"
    kerr=1
  fi
  # Every document has a catalog row in the matching README, and no row is stale.
  for doc in "$kdir"/docs/en/*.md; do
    base=$(basename "$doc")
    grep -q "docs/en/$base" "$kdir/README.md" 2>/dev/null || {
      echo "    $FAIL knowledge: docs/en/$base has no catalog row in README.md"; kerr=1; }
    grep -q "docs/ja/$base" "$kdir/README.ja.md" 2>/dev/null || {
      echo "    $FAIL knowledge: docs/ja/$base has no catalog row in README.ja.md"; kerr=1; }
  done
  # Heading depth: each document has ## chapters holding ### entries (see
  # knowledge_heading_depth), and a translation keeps the ##/### sequence
  # of its original. Contributions appended entries at the wrong depth until
  # six files had lost their chapter structure (repaired 2026-11-19).
  for doc in "$kdir"/docs/ja/*.md "$kdir"/docs/en/*.md; do
    [ -f "$doc" ] || continue
    rel=${doc#"$kdir"/}
    found=$(knowledge_heading_depth "$doc") || survived $? "reading $rel"
    while IFS= read -r why; do
      [ -n "$why" ] || continue
      echo "    $FAIL knowledge: $rel:$why"; kerr=1
    done <<< "$found"
  done
  for doc in "$kdir"/docs/ja/*.md; do
    base=$(basename "$doc")
    [ -f "$kdir/docs/en/$base" ] || continue
    depth_diff=$(knowledge_mirror_depth "$doc" "$kdir/docs/en/$base")
    if [ -n "$depth_diff" ]; then
      echo "    $FAIL knowledge: $base heading depths differ between ja and en — $depth_diff"
      kerr=1
    fi
  done
  if [ "$kerr" -eq 0 ]; then
    echo "    $PASS knowledge: en/ja mirror, catalog and heading depth consistent"
  else
    errors=$((errors + 1))
  fi
fi
echo ""

# Tap currency: the formula/cask a user installs from must point at the current
# release (see brew_version and check_tap above).
begin_section "homebrew-tap"
echo "==> homebrew-tap (standalone)"
tdir="$DEST/homebrew-tap"
if [ ! -d "$tdir/.git" ]; then
  echo "    $WARN not found locally (git clone https://github.com/nlink-jp/homebrew-tap) — NOT checked"
  skipped=$((skipped + 1))
else
  check_tap "$tdir"
fi
echo ""

# Path judgement (organization ADR-022): nlink-jp/pathguard is the one place
# it lives. What can rot silently: a consumer left on an old pathguard, a
# consumer growing a copy of the credential list again, and the runtimes'
# list (gem-agent / lagent internal/sandbox/lane.go, which do not depend on
# pathguard yet) drifting from pathguard's copy of it.
begin_section "pathguard"
echo "==> pathguard (lib-series/pathguard and its consumers)"
pgdir="$DEST/lib-series/pathguard"
if [ ! -e "$pgdir/.git" ]; then  # a submodule's .git is a file
  echo "    $WARN lib-series/pathguard not found locally — NOT checked"
  skipped=$((skipped + 1))
else
  pgerr=0 pgcount=0
  pglatest=$(git -C "$pgdir" describe --tags --abbrev=0 2>/dev/null || true)
  for gm in "$DEST"/*/*/go.mod; do
    [ -f "$gm" ] || continue
    pgver=$(grep -o 'github.com/nlink-jp/pathguard v[0-9][0-9.]*' "$gm" | awk '{print $2}' || true)
    [ -n "$pgver" ] || continue
    pgcount=$((pgcount + 1))
    cdir=$(dirname "$gm")
    cname="${cdir#"$DEST"/}"
    # Every consumer on the latest tag: a fix to the judgement reaches a
    # server only through its dependency.
    if [ -n "$pglatest" ] && [ "$pgver" != "$pglatest" ]; then
      echo "    $FAIL $cname requires pathguard $pgver, latest is $pglatest"
      pgerr=1
    fi
    # No copy of the list: a floor entry spelled in a consumer's own code is
    # how the nine copies this module replaced began.
    copies=$(grep -rlF -e '"Library/Keychains"' -e '".config/gcloud"' -e '".gnupg"' --include='*.go' "$cdir" 2>/dev/null | grep -v '_test\.go$' | grep -v '/vendor/' || true)
    if [ -n "$copies" ]; then
      echo "    $FAIL $cname spells a credential-floor entry in its own code (pathguard holds the list):"
      printf '%s\n' "$copies" | sed "s|^$DEST/|      |"
      pgerr=1
    fi
    # A path's place is pathguard.Where. The last of Forms is a middle hop
    # when a chain of links returns to an earlier spelling (pathguard v0.3.0),
    # and six consumers had taken it for the place.
    formsers=$(grep -rlF 'pathguard.Forms(' --include='*.go' "$cdir" 2>/dev/null | grep -v '_test\.go$' | grep -v '/vendor/' || true)
    if [ -n "$formsers" ]; then
      echo "    $FAIL $cname calls pathguard.Forms (use pathguard.Where for a path's place):"
      printf '%s\n' "$formsers" | sed "s|^$DEST/|      |"
      pgerr=1
    fi
  done
  # The runtimes' list is pathguard's list (testdata/runtime-lists.json).
  if command -v go >/dev/null 2>&1; then
    for lane in "$DEST/cli-series/gem-agent/internal/sandbox/lane.go" "$DEST/cli-series/lagent/internal/sandbox/lane.go"; do
      if [ ! -f "$lane" ]; then
        echo "    $WARN ${lane#"$DEST"/} not found — NOT compared"
        continue
      fi
      rc=0
      out=$(go run "$SCRIPT_DIR/runtime-lists.go" -lane "$lane" -fixture "$pgdir/testdata/runtime-lists.json" 2>&1) || rc=$?
      survived "$rc" "comparing ${lane#"$DEST"/}"
      if [ "$rc" -ne 0 ]; then
        echo "    $FAIL ${lane#"$DEST"/} differs from pathguard's runtime-lists.json:"
        printf '%s\n' "$out" | sed 's/^/      /'
        pgerr=1
      fi
    done
  else
    echo "    $WARN go not available — the runtimes' lists are NOT compared"
  fi
  if [ "$pgerr" -eq 0 ]; then
    echo "    $PASS pathguard: $pgcount consumer(s) on $pglatest, no copy of the list, no Forms-as-place, runtimes' lists match"
  else
    errors=$((errors + 1))
  fi
fi
echo ""

# Published binaries: what users download, against today's advisories.
begin_section "published binaries"
echo "==> published binaries (latest releases, govulncheck -mode=binary)"
check_published "$SCRIPT_DIR/published-vulns.py" "$DEST"
echo ""

# TOML decoding (organization ADR-026): no module requires a third-party TOML
# decoder itself; one that receives it through another dependency is named.
begin_section "TOML decoding"
echo "==> TOML decoding (nlink-jp/toml, ADR-026)"
tmerr=0 tmcount=0
for gm in "$DEST"/*/*/go.mod; do
  [ -f "$gm" ] || continue
  cname=$(dirname "$gm"); cname="${cname#"$DEST"/}"
  grep -q 'github.com/nlink-jp/toml v' "$gm" && tmcount=$((tmcount + 1))
  found=$(toml_third_party "$gm") || survived $? "reading $gm"
  while read -r kind mod; do
    case "$kind" in
      fail)
        echo "    $FAIL $cname requires $mod (read TOML with github.com/nlink-jp/toml)"
        tmerr=1 ;;
      indirect)
        echo "    $WARN $cname receives $mod only through another dependency (reported, not failed)" ;;
    esac
  done <<< "$found"
done
if [ "$tmerr" -eq 0 ]; then
  echo "    $PASS toml: $tmcount module(s) on nlink-jp/toml, none requires BurntSushi/toml or pelletier/go-toml itself"
else
  errors=$((errors + 1))
fi
echo ""

# MCP protocol (organization ADR-030 §6): every server, client and relay
# requires nlink-jp/mcp at its newest tag, none is built on another protocol
# layer, and outside the module only the names of §6 spell the handshake.
begin_section "MCP protocol module"
check_mcp_protocol "$DEST" "$repos"
echo ""

# Machine-level agent guards. Repo conventions cannot enforce these — they
# live in ~/.claude — so audit them here instead of trusting that whoever
# set the machine up remembered.
begin_section "agent guards"
echo "==> agent guards (this machine)"
if [ -x "$SCRIPT_DIR/install-claude-guards.sh" ]; then
  rc=0
  "$SCRIPT_DIR/install-claude-guards.sh" --check || rc=$?
  survived "$rc" "running install-claude-guards.sh --check"
  [ "$rc" -eq 0 ] || errors=$((errors + 1))
else
  echo "    $WARN install-claude-guards.sh not found or not executable"
fi
echo ""

begin_section "verdict"
run_finished=1
if ! verdict "$errors" "$skipped"; then
  exit 1
fi
