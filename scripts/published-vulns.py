#!/usr/bin/env python3
"""published-vulns.py — known vulnerabilities in the binaries users download.

Usage: published-vulns.py ORG_ROOT

`make vuln` reads the source with the Go installed today, so it passes on a
repository whose published binaries were built with an older Go: on 2026-12-31
it was clean for 53 tools whose releases carried standard-library advisories.
This reads the release assets themselves.

For every repository that is not archived, each archive of the latest release is
opened and `govulncheck -mode=binary` run on every Go binary in it — for a GUI,
the CLI inside the .app. The archive is taken from the repository's dist/ when
its sha256 is the one GitHub reports, and downloaded otherwise. What the scan
needs is extracted once (`govulncheck -mode=extract`) and kept under the user's
cache directory by the asset's sha256; every run scans it against the current
database.

A finding means the affected function is in the binary, not that it is called.

Output, one line each, for check-org.sh:
  FAIL <repo> <tag>: ...   a finding that has a fix
  NOTE <repo> <tag>: ...   a finding nobody has fixed yet
  SKIP ...                 something that was not examined
  OK <binaries> <archives> <repositories>
Exit status 0 when it ran to the end, whatever it found.
"""
import glob
import gzip
import hashlib
import json
import os
import subprocess
import sys
import tarfile
import tempfile
import zipfile
from concurrent.futures import ThreadPoolExecutor

ORG = "nlink-jp"
WORKERS = 6
ASSETS = 50
# Mach-O (64-bit, universal) and ELF; a PE file starts with MZ.
MAGIC = (b"\xcf\xfa\xed\xfe", b"\xca\xfe\xba\xbe", b"\x7fELF")
QUERY = """query($endCursor:String){organization(login:"%s"){repositories(first:50,after:$endCursor){
pageInfo{hasNextPage endCursor} nodes{name isArchived latestRelease{tagName
releaseAssets(first:%d){totalCount nodes{name digest}}}}}}}""" % (ORG, ASSETS)


class NotExamined(Exception):
    pass


def run(*cmd, stdin=None):
    try:
        return subprocess.run(cmd, input=stdin, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    except FileNotFoundError:
        raise NotExamined(f"{cmd[0]} is not installed")


def said(result):
    lines = result.stderr.decode("utf-8", "replace").strip().splitlines()
    return lines[-1] if lines else f"exit status {result.returncode}"


def documents(text):
    """The JSON values of a stream, one after another."""
    decoder, at = json.JSONDecoder(), 0
    while True:
        while at < len(text) and text[at].isspace():
            at += 1
        if at == len(text):
            return
        value, at = decoder.raw_decode(text, at)
        yield value


def releases():
    got = run("gh", "api", "graphql", "--paginate", "-f", "query=" + QUERY)
    if got.returncode:
        raise NotExamined("the releases could not be listed: " + said(got))
    found = []
    for page in documents(got.stdout.decode()):
        for repo in page["data"]["organization"]["repositories"]["nodes"]:
            if not repo["isArchived"] and repo["latestRelease"]:
                found.append((repo["name"], repo["latestRelease"]))
    if not found:
        raise NotExamined("GitHub listed no release")
    return found


def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def members(path):
    """(name, bytes) of every executable image in an archive."""
    if path.endswith(".zip"):
        with zipfile.ZipFile(path) as z:
            for info in z.infolist():
                if not info.is_dir():
                    with z.open(info) as f:
                        head = f.read(4)
                        if head in MAGIC or head[:2] == b"MZ":
                            yield info.filename, head + f.read()
    else:
        with tarfile.open(path) as t:
            for info in t:
                if info.isfile():
                    f = t.extractfile(info)
                    head = f.read(4)
                    if head in MAGIC or head[:2] == b"MZ":
                        yield info.name, head + f.read()


def extract(path, into):
    """Write one <n>.gz per Go binary in the archive, and index.json naming them."""
    names = []
    with tempfile.TemporaryDirectory() as tmp:
        for name, data in members(path):
            binary = os.path.join(tmp, "binary")
            with open(binary, "wb") as f:
                f.write(data)
            # Without the bit, go version passes over a non-Go file in silence.
            os.chmod(binary, 0o700)
            version = run("go", "version", binary)
            # It exits 0 on a file that is not a Go binary, too.
            if version.returncode or not version.stdout.strip():
                if b"not a Go executable" in version.stderr:
                    continue
                raise NotExamined(f"{name}: go version: {said(version)}")
            blob = run("govulncheck", "-mode=extract", binary)
            if blob.returncode or not blob.stdout:
                raise NotExamined(f"{name}: govulncheck -mode=extract: {said(blob)}")
            with gzip.open(os.path.join(into, f"{len(names)}.gz"), "wb") as f:
                f.write(blob.stdout)
            names.append(name)
    # Written last and moved into place: an interrupted run leaves no index.
    part = os.path.join(into, "index.part")
    with open(part, "w") as f:
        json.dump(names, f)
    os.replace(part, os.path.join(into, "index.json"))
    return names


def blobs(root, cache, repo, tag, asset):
    """The extracted binaries of one asset, from the cache or made now."""
    algorithm, _, digest = (asset["digest"] or "").partition(":")
    if algorithm != "sha256" or len(digest) != 64:
        raise NotExamined("GitHub reports no sha256 for it")
    kept = os.path.join(cache, digest)
    index = os.path.join(kept, "index.json")
    if os.path.exists(index):
        with open(index) as f:
            names = json.load(f)
    else:
        os.makedirs(kept, exist_ok=True)
        for local in glob.glob(os.path.join(glob.escape(root), "*", glob.escape(repo), "dist", glob.escape(asset["name"]))):
            if sha256(local) == digest:
                names = extract(local, kept)
                break
        else:
            with tempfile.TemporaryDirectory() as tmp:
                got = run("gh", "release", "download", tag, "-R", f"{ORG}/{repo}", "-p", asset["name"], "-D", tmp)
                path = os.path.join(tmp, asset["name"])
                if got.returncode or not os.path.exists(path):
                    raise NotExamined("download failed: " + said(got))
                if sha256(path) != digest:
                    raise NotExamined("the download is not the file GitHub lists")
                names = extract(path, kept)
    return [os.path.join(kept, f"{i}.gz") for i in range(len(names))]


def scan(blob):
    """({advisory: fixed version or ""}, Go version) of one extracted binary."""
    with gzip.open(blob) as f, tempfile.NamedTemporaryFile() as plain:
        plain.write(f.read())
        plain.flush()
        got = run("govulncheck", "-mode=binary", "-format", "json", plain.name)
    if got.returncode:
        raise NotExamined("govulncheck -mode=binary: " + said(got))
    found, go = {}, None
    for message in documents(got.stdout.decode()):
        if "SBOM" in message:
            go = message["SBOM"].get("go_version")
        finding = message.get("finding")
        # A finding without a function says only that the module is there.
        if finding and finding["trace"][0].get("function"):
            found[finding["osv"]] = finding.get("fixed_version", "")
    if not go:
        raise NotExamined("govulncheck reported no Go version")
    return found, go


def examine(root, cache, repo, tag, asset):
    try:
        if not asset["name"].endswith((".zip", ".tar.gz", ".tgz")):
            raise NotExamined("not an archive this reads")
        return [scan(b) for b in blobs(root, cache, repo, tag, asset)], None
    except NotExamined as e:
        return [], str(e)
    except (OSError, EOFError, ValueError, KeyError, tarfile.TarError, zipfile.BadZipFile) as e:
        return [], f"{type(e).__name__}: {e}"


def forget_others(cache, digests):
    """Drop what was kept for assets that are no longer a latest release's."""
    for name in os.listdir(cache):
        kept = os.path.join(cache, name)
        if len(name) != 64 or name in digests or not os.path.isdir(kept):
            continue
        for file in os.listdir(kept):
            os.unlink(os.path.join(kept, file))
        os.rmdir(kept)


def main(root):
    cache = os.environ.get("PUBLISHED_VULNS_CACHE") or os.path.expanduser("~/Library/Caches/nlink-jp-published-vulns")
    os.makedirs(cache, exist_ok=True)
    listed = releases()
    work, binaries, archives = [], 0, 0
    for repo, release in listed:
        assets = release["releaseAssets"]
        if assets["totalCount"] > len(assets["nodes"]):
            print(f"SKIP {repo} {release['tagName']}: {assets['totalCount']} assets, more than this lists")
        work += [(repo, release["tagName"], a) for a in assets["nodes"]]
    with ThreadPoolExecutor(WORKERS) as pool:
        results = list(pool.map(lambda w: examine(root, cache, *w), work))
    merged = {}
    for (repo, tag, asset), (scans, why) in zip(work, results):
        if why:
            print(f"SKIP {repo} {tag}: {asset['name']}: {why}")
            continue
        archives += 1
        binaries += len(scans)
        for found, go in scans:
            fixes, versions = merged.setdefault((repo, tag), ({}, set()))
            fixes.update(found)
            versions.add(go)
    for (repo, tag), (fixes, versions) in sorted(merged.items()):
        for word, ids, tail in (
            ("FAIL", sorted(i for i, f in fixes.items() if f), ""),
            ("NOTE", sorted(i for i, f in fixes.items() if not f), " (no fix published)"),
        ):
            if ids:
                print(f"{word} {repo} {tag}: {', '.join(ids)}{tail} — built with {', '.join(sorted(versions))}")
    print(f"OK {binaries} {archives} {len({w[0] for w in work})}")
    forget_others(cache, {(a["digest"] or "").partition(":")[2] for _, _, a in work})


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: published-vulns.py ORG_ROOT")
    try:
        main(sys.argv[1])
    except NotExamined as e:
        print(f"SKIP {e}")
