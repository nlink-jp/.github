# ADR-031: One module for the MCP tool conventions — the servers stop transplanting them

| Field | Value |
|-------|-------|
| Status | **Accepted** (2026-11-28) — §4 and §6 carried out 2026-11-29: the relays released on `IsEraProbe` and ADR-030 §6 names no line; the last server moved and `check-org.sh` holds both floors and the no-copies check |
| Date | 2026-11-28 |
| Binds | organization |
| Amends | [ADR-021](021-work-dir-contract.md) §10 (enforcement by transplanted copies); [ADR-030](030-mcp-dual-era-protocol-module.md) §2 (a note on what the protocol module leaves out) and §6 (newest tag → floor; named lines) |
| Decision makers | nlink-jp maintainers |
| Triggered by | The owner's review on 2026-11-28, after ADR-030's migration finished, of where the move onto nlink-jp/mcp had strained the design; and measurements the same day showing that the copies had only moved one layer up |

## Context

### The copies moved one layer up

ADR-030 put the MCP protocol in one module because copies of the same code had
misread the specification differently. The migration onto it finished on
2026-11-28. Measured that day over the 32 in-house servers:

| What each server still holds | Measured |
|---|---|
| A layer adapting its tools to the module (`internal/mcpserver`, or `internal/mcp/server.go`) | 13 servers × 189–257 lines, two pairs compared differing only in their import lines; 19 servers × 100–370 lines, each defining its own result types |
| Argument decoding (`decodeArgs` and its kin) | 17 or more copies. **22 servers fixed the same hole separately during the migration**: `encoding/json` matches names case-insensitively, so `{"URL": …}` passed as the declared `url` — against ADR-021 §4's closed list |
| Structured tool errors (`internal/toolerr`) | 11 copies, one with an extra field (`retryable`) |
| Background-job management for `check_job`-style work (ADR-030 §4) | 6 copies, 1,894 lines, every one exposing `Submit` / `Get` / `Wait`. The same defects appeared in several: a job taken from the queue after a cancellation still started (3), a cancellation was recorded as a failure (5 or more), resources were freed while a job still used them (6) |
| Serving boilerplate: signals, stdio, options | every server; all 32 override the module's `QueueDepth` default of 16 with 256 |

These are not the specification. They are the organization's own conventions:
ADR-021's argument and `_meta` rules, its structured errors, its schema
architecture test, and the job handle ADR-030 §4 chose over the tasks
extension. ADR-030 §2 kept the protocol module to "the protocol layer, and
nothing else", and its alternatives table noted that "the tools' own
conventions … would still sit on top" — without saying where they would sit.
ADR-021 §10 had said where: in each server, transplanted, because "there is
no shared Go module across these servers". ADR-022 already ended that for the
work-directory judgement (nlink-jp/pathguard). The rest is still copied, and
it fails the way ADR-030 says copies fail.

### "The newest tag" makes releases that change nothing

ADR-030 §6 requires every consumer to be on the protocol module's newest tag.
Module v0.2.0 changed only the client's line reading; module v0.3.0 changed
only `server.ToolServer`. Each time, consumers that use neither still had to
release: two relays on 2026-11-27, two relays and two clients on 2026-11-28,
each a patch release whose changelog says its behaviour does not change.
Folding the conventions into the same rule would multiply that by 32.
ADR-028 (withdrawn for scope, not for this idea) had already proposed a floor.

### A line of shipping code named in an organization record

ADR-030 §6 as amended on 2026-11-28 names, in two relays, the line
`if out.method == "server/discover" {` — the relays choose a log line by the
method they forwarded, because the module's `httpwire.Classify` does not say
whether a legacy upstream refused the era probe. An organization record that
must change whenever a repository rewrites one line couples the record to
that repository's code, which ADR-025 keeps apart.

## Decision

### 1. One module holds the tool conventions

A new standard-library-only Go module in lib-series (working name
`nlink-jp/mcptool`; its RFP settles the name) holds what every in-house MCP
server repeats on top of the protocol, and nothing it does not repeat:

- **Arguments.** A tool declares its arguments; the module decodes them before
  the handler runs — declared names only, matched exactly (case included);
  an unknown name, a wrong type and a missing required argument are refused
  naming the argument (ADR-021 §4). A handler that takes its arguments raw
  says so in its registration, where review sees it.
- **Errors.** The structured tool error `{code, message, details}` as an
  `isError` result (ADR-030 §2: tool failures stay tool results). Codes stay
  each server's.
- **Results.** A value as one JSON text block, blocks as given, image blocks.
- **`_meta` and the work directory.** Reading the per-call `_meta` keys the
  runtimes send (`jp.nlink/work_dir`, ADR-021 §9), and resolving a tool's
  `work_dir` from its argument and `_meta` (ADR-021 §2) through
  nlink-jp/pathguard's judgement, its refusals carried as the structured
  error. *(Added 2026-11-28: nine servers held this adapter, 110–121 lines
  each, differing by 6–47 lines.)*
- **Serving.** stdio, SIGINT and SIGTERM, the options the fleet uses, an
  optional guard that keeps stdout for the protocol when a linked C library
  writes to it (three servers move fd 1 aside today), and a shutdown phase after `Serve` returns that cancels background work, waits
  for it within a bound, and frees resources only when it stopped.
- **Background jobs.** The `check_job` handle of ADR-030 §4: submit, get,
  wait; each job under a context beneath the server's; the context checked
  after a job is dequeued; a cancelled job recorded as cancelled; a panic
  inside a job recorded as its failure, not the end of the process (five of
  the six managers let it end the process). The work itself is a function the
  server passes.
- **Test helpers.** Opening a server with nlink-jp/mcp's client over a pipe,
  the three probe clients of ADR-030 §7, and ADR-021 §10's schema
  architecture test, called in one line.

It depends on the standard library, nlink-jp/mcp and nlink-jp/pathguard
only *(amended 2026-11-28: pathguard added, for the work-directory adapter)*. It does not hold
the tools, their schemas, their error codes or their response budgets (each
server's budgets mean different things), the work-directory judgement itself
(nlink-jp/pathguard, ADR-022; this module only carries its answer), or the protocol (nlink-jp/mcp). It is a new
project and goes through RFP and design before code (ADR-029); the RFP takes
its requirements from the copies measured above and adds nothing they do not
do.

### 2. The protocol module keeps its scope

ADR-030 §2 is unchanged in substance; it gains a note that the conventions
sit in this ADR's module. nlink-jp/mcp is released when the specification or
its own defects require it; the conventions module when the organization's
rules or its own defects do.

### 3. Versions are floors, for both modules

ADR-030 §6's "newest tag" becomes a floor. Every consumer requires at least
the floor of each module it uses. A floor is raised only when a release fixes
something every consumer of that module must have — a defect it is exposed
to, or a revision of the specification it must speak — and the table below
records why each floor stands where it does. A release that no consumer must
have raises no floor; a consumer takes it with its next change.

| Module | Floor | Why |
|---|---|---|
| `github.com/nlink-jp/mcp` | v0.3.0 | Every consumer is on it (2026-11-28); v0.3.0 answers calls received before end of input, which the servers' piped use relies on |
| `github.com/nlink-jp/mcptool` | v0.1.1 | Set when the first server migrated (asn-lookup v0.5.0, 2026-11-28); v0.1.1 refuses an argument type with a pointer-only cycle behind a slice or map (`[]P`, `type P *P`), which v0.1.0 registered and whose call then looped for ever |
| `github.com/nlink-jp/mcptool`, for a consumer importing `mcptool/workdir` | v0.1.5 | v0.1.5 leaves a missing required `work_dir` to `workdir.Resolve`: named in `_meta` alone it is used (ADR-021 §2, the gem-agent/lagent channel), and with neither it is `work_dir_required` (§4). Up to v0.1.3 every tool requiring `work_dir` refused both as `missing_argument`; v0.1.4 fixed only the first (2026-11-28, found by data-toolbox-mcp's migration and e2e) |

`check-org.sh` holds the same floors, changed in the same commit as this
table.

### 4. Only test programs are named

ADR-030 §6 keeps naming, by file, test programs outside `_test.go` that stand
in for a peer. It names no line of shipping code. nlink-jp/mcp's `Tracker`
reports whether the request a legacy upstream refused was the era probe
(`IsEraProbe`, module v0.4.0), so the relays no longer spell the method; until both relays release on that version, their
named lines stay, and the check reports them as `[!!]` once they spell it no
more. *(Done 2026-11-29: mcp-bridge v0.4.5 and slack-mcp-extender v0.6.3; the
names left ADR-030 §6 and `check-org.sh` together.)*

### 5. Migration

Every in-house MCP server moves onto the conventions module, each in its own
release (ADR-025). As with ADR-030 the work follows one written migration
policy and runs in order — the module, one reference server per family, then
the rest — with twins and siblings moved as a set. The relays and clients use
none of the conventions and do not move.

### 6. Enforcement

When the last server has moved, `check-org.sh` gains:

- **the floors** of §3 for both modules;
- **no copies** — outside the conventions module, no shipped Go code builds
  nlink-jp/mcp's `ToolServer` (`server.New`). A server can only serve through
  the conventions module, and with arguments decoded before its handlers run
  there is no place left for a copy of the decoder.

*(Done 2026-11-29, after pcap-analyzer-mcp v0.8.0 moved last: the check reads
every tracked Go file outside `_test.go` and vendor/ that imports
`nlink-jp/mcp/server` and calls its `New`, under the import's own name, and
allows it only in nlink-jp/mcptool. The relays import the package for
`Inspect` and `ShapeResult`, which build no server.)*

ADR-021 §10's schema architecture test stays a test in each repository; its
body moves into the module and each repository calls it.

### 7. Not decided here

nlink-jp/pathguard (ADR-022) and nlink-jp/toml (ADR-026) also require their
newest tag. Whether they move to floors is their owners' judgement.

## Consequences

- One release of each server, 32 in all, plus the relays' release for §4.
  Each removes its adapting layer, decoder, error type, job manager and
  serving boilerplate.
- A defect in a convention is fixed once, and reaches every server by a floor
  raise — one release each, as before, but of code that was fixed once and
  tested once.
- A module release that changes nothing a consumer uses makes no release of
  that consumer.
- A server whose job does not fit the module's job shape keeps its own and
  says so in its ADR; the RFP measures the six against the shape first.

## Alternatives considered

| Alternative | Why not |
|---|---|
| Put the conventions in nlink-jp/mcp | One source of truth per module: the protocol follows the specification, the conventions follow the organization's ADRs. In one module every convention change would release the protocol module too |
| Keep transplanting, and compare the copies byte for byte (as ADR-006 does for the skill validator) | Twenty-two identical copies of a wrong decoder are still wrong twenty-two times; byte equality proves the copies agree, not that they are right, and every fix is still applied in every copy |
| Move each server when it is next changed | The owner's judgement (2026-11-28): the copies would stay for an unbounded time, with the defect classes above live in each |
| Keep "the newest tag" | Measured: six releases in two days that changed nothing |

## References

- ADR-021, ADR-022, ADR-025, ADR-028 (withdrawn; the floor), ADR-029, ADR-030
- nlink-jp/mcp v0.3.0: `docs/en/server-migration.md`
- The migration records of the 32 servers (each repository's ADR of 2026-11-27/28)
