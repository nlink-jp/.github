# ADR-030: MCP 2026-07-28 — every server and client serves both eras, through one protocol module

| Field | Value |
|-------|-------|
| Status | **Accepted** — §1 and §2 (relays) amended 2026-11-27: relays pass their client's era through instead of converting it; §2 (note) and §6 (floor, no named lines of shipping code) amended 2026-11-28 by [ADR-031](031-mcp-tool-conventions-module.md) |
| Date | 2026-11-27 |
| Binds | organization |
| Decision makers | nlink-jp maintainers |
| Triggered by | MCP revision 2026-07-28 (released 2026-07-28) removing the `initialize` handshake and sessions; a measurement on 2026-11-27 of how the clients and upstream servers the fleet meets have moved; and twelve servers found echoing the requested protocol version — one of several places where copies of the same protocol code had misread the specification differently |

## Context

### What the revision changes

MCP 2026-07-28 is the first revision that is not backward compatible on the
wire. A request carries its protocol version, client capabilities and client
identity in `_meta` (`io.modelcontextprotocol/protocolVersion`,
`…/clientCapabilities`, `…/clientInfo`); there is no `initialize`, no
`notifications/initialized`, no session, no `Mcp-Session-Id`. Servers **MUST**
implement `server/discover`. Every result carries `resultType`; the results of
`server/discover`, the three list methods, `resources/read` and
`resources/templates/list` carry `ttlMs` and `cacheScope`. A version the server
does not serve is answered with `UnsupportedProtocolVersionError` (`-32022`).
On Streamable HTTP every POST carries `MCP-Protocol-Version`, `Mcp-Method`
and, for `tools/call` / `resources/read` / `prompts/get`, `Mcp-Name`; a client
**MUST** also mirror every tool parameter a server marks with `x-mcp-header`
into an `Mcp-Param-{Name}` header. Removed: `ping`, `logging/setLevel`,
`notifications/roots/list_changed`, `resources/subscribe` / `unsubscribe`, the
HTTP GET stream and SSE resumption. Roots, Sampling and Logging are deprecated
(earliest removal: the first revision on or after 2027-07-28).

The specification names the eras **legacy** (handshake, up to 2025-11-25),
**modern** (per-request `_meta`) and **dual-era** (both). Its compatibility
matrix: a legacy client cannot use a modern-only server, a modern-only client
cannot use a legacy server; anything dual-era on either side works. A dual-era
client on stdio probes with `server/discover`, falls back to `initialize` on
any error that is not a recognized modern error, and **does not** fall back on
a recognized modern error (`basic/transports/stdio.mdx` §Backward
Compatibility). On HTTP it sends a modern request and inspects a `400` body
the same way (`streamable-http.mdx` §Backward Compatibility).

### What the fleet is today

Every in-house MCP implementation is legacy. Its protocol layer is written on
the standard library and copied from one of two server skeletons, the lookup
one in two variants:

| Family | Count | Where the protocol lives |
|---|---|---|
| Server skeleton (`internal/mcpserver`, `jsonrpc` package) | 13 | data-toolbox-mcp, pcap-analyzer-mcp, bigquery-mcp, splunk-mcp, chrome-pilot-mcp, ask-gemini-mcp, ask-llm-mcp, report-studio-mcp, gem-scribe, image-forge, video-studio-mcp, voice-scribe, voice-studio-mcp |
| Lookup skeleton, negotiating (`internal/mcp/server.go`) | 12 | abuse, asn, cert, doh, icloud-relay, mac, malware, rdns, tor-exit, urlscan, vpn, whois -lookup |
| Lookup skeleton, fixed version (`internal/mcp/server.go`) | 7 | cve, gti, opencti, otx, shodan -lookup, brave-search, web-fetch |
| Clients | 3 | gem-agent, lagent, shell-agent-v2 (archived on 2026-11-27 instead of migrated; see §5) |
| HTTP relays (stdio ⇄ Streamable HTTP) | 2 | mcp-bridge, slack-mcp-extender |

The families have drifted. On 2026-11-27 the twelve negotiating lookup servers
were found to echo whatever `protocolVersion` the client sent — asked for
2026-07-28 they claimed it — and were fixed and released the same day. The
same requirement, implemented in each copy, went wrong differently in another:
web-fetch names 2025-03-26, which requires accepting JSON-RPC batches, and
answers a batch with a parse error (`internal/mcp/server.go`, read in the
code). Each copy is a separate place for the specification to be misread.

### What the fleet meets (measured 2026-11-27, macOS)

| Peer | Era | How it was measured | Record |
|---|---|---|---|
| Claude Code 2.1.311 (CLI) | dual-era | A probe server recording every line: the client sent `server/discover` with 2026-07-28 first, fell back to `initialize` 2025-11-25 on `-32601`, and used a modern-only probe with `_meta` and no handshake | line log |
| GitHub hosted MCP server | dual-era | A modern request through mcp-bridge returned `-32020` (header required); `initialize` also succeeds. Its results already carry `ttlMs` / `cacheScope`, and its tool schemas mark `owner` / `repo` with `x-mcp-header` | line log (Claude Code through a logging wrapper) |
| Obsidian MCP plugin | dual-era | Same method: `-32020` (`Mcp-Method` absent); `initialize` succeeds | probe output, not saved |
| Slack official MCP server | legacy | `-32601` for `server/discover`; `initialize` 2025-06-18 | probe output, not saved |
| An embedded KVM device server | legacy | HTTP 400 for `server/discover`; `initialize` 2025-11-25 | probe output, not saved |
| All 26 installed in-house stdio servers | legacy | `-32601` for `server/discover` within milliseconds — a dual-era client falls back correctly | probe output, not saved |
| Codex, Claude desktop chat | **not measured** | Codex is not installed on the measuring machine; measuring the desktop chat needs a config edit and an app restart | — (Codex spoke 2025-06-18 on 2026-09-13: from the maintainer's notes, not a log) |

One measurement shows where the fleet is already fragile. Claude Code, started
on mcp-bridge in front of GitHub, sent `server/discover`; the relay forwarded
it without the headers, and GitHub answered with the **modern** error
`-32020`. Claude Code then fell back to `initialize` and worked. The
specification says a recognized modern error means *do not fall back* — so
the connection works today only because this client is more lenient than the
specification asks. A dual-era client that follows the text, or a Claude Code
release that tightens it, gets no GitHub tools through mcp-bridge.

### What breaks, and when

Every measured connection works today, but the relays already rest on
leniency in both directions. Toward the client, as above. Toward the upstream,
neither relay sends `MCP-Protocol-Version` — required on HTTP since 2025-06-18
— and each request is served only because a server **MAY** read a missing
header as 2025-03-26 (`streamable-http.mdx` §Protocol Version Header; read in
the code of both relays). What breaks, in the order it can happen:

1. **HTTP relays** — when an upstream goes modern-only, stops accepting the
   missing header, or a client applies the fallback rule strictly. The timing
   belongs to others.
2. **Our clients** — when they meet a modern-only server. None was found.
3. **Our servers** — when a client the operator uses drops legacy. Being
   dual-era is a MAY for clients, and the specification says nothing about
   how long the fallback lasts.

## Decision

### 1. Every in-house MCP server and client is dual-era

Servers answer legacy clients (`initialize`, negotiated per §3) and
modern clients (per-request `_meta`) on the same stdio process, as the
specification allows. Clients probe and fall back as the specification
prescribes. Relays pass the era their client opens through to the upstream
unchanged, and add what the specification requires of an HTTP client (the
headers derived from the body, `x-mcp-header` mirroring, removing tools with
invalid marks) — they neither convert the era nor answer `initialize` or
`server/discover` themselves. A relay is therefore dual-era whenever its
client is; a legacy-only client reaches a modern-only upstream only after its
own migration. *(Amended 2026-11-27: the first text read "dual-era on both
faces: toward their client as a server, toward their upstream as a client",
which only an era-converting relay meets. The relays' design — mcp-bridge
ADR-0008, slack-mcp-extender ADR-0005 — chose pass-through, because
conversion makes the relay a protocol endpoint and some modern results, such
as `input_required`, have no legacy form. Every upstream measured on
2026-11-27 still accepts the legacy era.)* No implementation is modern-only;
dropping legacy is a later decision of its own, taken when measurement shows
no peer the fleet uses still needs it.

### 2. The protocol lives in one module, in lib-series

A new standard-library-only Go module in lib-series (working name
`nlink-jp/mcp`; its RFP settles the name) holds the protocol layer, and
nothing else:

- **Server side:** stdio framing; era selection from how the client opens
  (`initialize` → legacy for that process; `_meta` → modern per request);
  version negotiation for both eras; `server/discover`; per-request `_meta`
  validation and `UnsupportedProtocolVersionError`; `resultType`;
  `serverInfo` in result `_meta`; `ttlMs` / `cacheScope` on the results that
  require them; `tools/list` in a deterministic order; `notifications/cancelled`
  intake; error codes as the specification allocates them — the JSON-RPC
  standard codes, the specification's own codes (`-32020`–`-32099`) with
  their defined meanings only, nothing new in the legacy sub-range
  (`-32000`–`-32019`), and any code of our own outside `-32768`–`-32000`.
  Tool failures stay tool results with structured content, not JSON-RPC
  errors.
- **Client side:** the stdio probe with `server/discover` and the fallback
  rule (not keyed to one code; no fallback on a recognized modern error);
  absent `resultType` read as `complete`; on HTTP, the modern headers derived
  from the body (`MCP-Protocol-Version`, `Mcp-Method`, `Mcp-Name`) and the
  `Mcp-Param-{Name}` headers for every parameter a tool's schema marks with
  `x-mcp-header`, both with the Base64 sentinel encoding; and the `400`-body
  inspection, for a client that chooses its era itself over HTTP (such as
  mcp-bridge's `inspect`) — a pass-through relay instead delivers the
  upstream's answer, so that its own client decides (§1). On HTTP to a legacy
  upstream, the `MCP-Protocol-Version` header the earlier revisions already
  require.

A server keeps its tools, their schemas and their handlers; the work-dir
judgement stays in `nlink-jp/pathguard` (ADR-022). *(Note, [ADR-031](031-mcp-tool-conventions-module.md),
2026-11-28: what every server repeats on top of the protocol — argument
decoding, structured tool errors, results, `_meta`, serving, background jobs and
their test helpers — sits in ADR-031's conventions module, not here.)* The module is a new
project and goes through RFP and design before code (ADR-029).

### 3. Versions

- **Legacy:** 2025-11-25, 2025-06-18 and 2024-11-05 — the revisions a
  tools-only stdio server meets. A requested version on the list is answered
  with itself; anything else with 2025-11-25. **2025-03-26 is not offered**:
  it requires accepting JSON-RPC batches. (The rule the twelve lookup servers
  follow since 2026-11-27.)
- **Modern:** 2026-07-28. A later revision is added by a release of the
  module, after reading that revision's server-side requirements.

### 4. What the fleet does not adopt

| Feature | Why not |
|---|---|
| Roots | Deprecated. The fleet already passes directories as a per-call argument (ADR-021) — the specification's own migration path |
| Sampling | Deprecated. Servers that need a model call a provider API directly |
| Logging (`notifications/message`, `logLevel`) | Deprecated. Servers log to stderr; a server emits no `notifications/message` |
| `subscriptions/listen` | No server's tool, prompt or resource list changes while it runs |
| Tasks extension | Long work already uses ordinary tools with a server-minted handle (`check_job`), which is what the revision recommends for cross-call state |
| Multi round-trip requests (`input_required`) | No server sends requests to the client |

A server that later needs one of these brings it to the module as a design
change, not as a local addition.

### 5. Order

Each project migrates in its own work, with its own design note, tests and
release (ADR-025); this ADR is the requirement each of them meets, and an
issue on each repository carries it. The recommended order follows §What
breaks:

1. The module, released.
2. mcp-bridge and slack-mcp-extender.
3. gem-agent, lagent. *(Amended 2026-11-27: shell-agent-v2 was archived instead of migrated — its MCP support
   started the archived mcp-guardian as a child, and the operator chose to retire the app rather than carry a
   client for a frozen peer.)*
4. The servers, family by family (the lookup families first: they share one
   shape, so the first migration is the reference for the rest).

### 6. Enforcement

`check-org.sh` gains a check, as for pathguard: every MCP server and client
requires the module at its latest tag, and no repository outside the module
handles `initialize` or `server/discover` itself. A second client inside a
relay (mcp-bridge's `inspect`) is not an exception: it uses the module like
the relay. Test code that stands in for a peer — gem-agent's probe servers
under `tools/`, lagent's fixture under `bench/`, the e2e harness clients of
pcap-analyzer-mcp and voice-studio-mcp — is exempt, and the check lists those
paths by name rather than by pattern. *(Amended 2026-11-27: the tests of
gem-agent's and lagent's `internal/mcp` (`internal/mcp/*_test.go`) are
exempt too. They stand in for misbehaving peers — one that stops reading,
exits midway or sends over-long lines — which the module's probe servers do
not model; tests of a well-behaved peer use the module's probe server
(gem-agent ADR-0126 §7, lagent ADR-0056 §8).)*

*(Amended 2026-11-28, when the check was added; issue nlink-jp/.github#2.
This paragraph replaces the names above.)* What the check reads, and the
names it lists:

- **The require.** Every `go.mod` of a series repository that requires
  `github.com/nlink-jp/mcp` requires the newest tag of `lib-series/mcp`. A
  `go.mod` that requires `github.com/mark3labs/mcp-go` or
  `github.com/modelcontextprotocol/go-sdk` fails: a server built on another
  protocol layer spells neither method itself and would otherwise pass both
  halves of the check.
- **What is read.** In every series repository except `lib-series/mcp`, the
  tracked Go files other than `_test.go`, the shell scripts, the Python files
  and the Makefiles, outside `vendor/` and `third_party/`. A file fails when it
  spells `initialize` or `server/discover` as a quoted string.
- **What is not read: `_test.go` and documents.** Measured on 2026-11-28, 89
  `_test.go` files in 43 directories spell one of the names, and most of them
  write no handshake: the servers' tests send their request lines through a
  helper that opens the server with the module's client and answers an
  `initialize` line from what the client learnt on opening (server-migration
  policy §6); the relays' and clients' tests use the names as data or as a
  stand-in upstream. A test that does write the handshake by hand runs against
  the module, so a misreading fails that test. The code that ships is where a
  misreading stays silent — the version echo that triggered this ADR was in
  server code, not in a test.
- **Named files** — test programs outside `_test.go` that stand in for a peer:
  - `cli-series/gem-agent/tools/coverageprobe/serve.go` and
    `cli-series/gem-agent/tools/evidenceprobe/serve.go` (probe servers);
  - `cli-series/lagent/bench/mcpfixture/main.go` and
    `cli-series/lagent/bench/mcpfixture/tickets.go` (the bench fixture);
  - `scripts/e2e.sh` of `cybersecurity-series/doh-lookup`, `malware-lookup`,
    `otx-lookup`, `rdns-lookup` and `util-series/brave-search`, `web-fetch`
    (e2e clients driving the binary over stdio, some with broken lines).
- **Named lines** — in code that ships, the line is named, not the file, so
  any other spelling in the same file fails:
  `if out.method == "server/discover" {` in
  `util-series/mcp-bridge/internal/transport/streamhttp.go` and in
  `chatops-series/slack-mcp-extender/internal/transport/sse.go`. It only
  chooses the log line when a legacy upstream refuses the era probe; the
  message the relay delivers is the module's (`httpwire.Classify`) either way.
- **No longer named.** The e2e harness clients of pcap-analyzer-mcp and
  voice-studio-mcp open the server with the module's client now. The
  `internal/mcp` tests of gem-agent and lagent, and the e2e and server tests
  issue #2 proposed (`e2e/live_test.go`, `e2e/binary_live_test.go`,
  data-toolbox-mcp's `e2e/`, pcap-analyzer-mcp's
  `internal/mcpserver/server_test.go`), are `_test.go` files;
  `util-series/splunk-mcp/BUILD.md` is a document.
- A name is added or removed only by amending this section. A named file or
  line that no longer spells either method is reported (`[!!]`), not failed,
  so that the next amendment can drop it.

*(Amended 2026-11-28 by [ADR-031](031-mcp-tool-conventions-module.md) §3–§4.)*
The require is a **floor**, not the newest tag: every consumer requires at least
the floor ADR-031 §3 records, raised only when a release fixes something every
consumer must have. No line of shipping code is named: the relays' named lines
above stay until both relays release on the nlink-jp/mcp version whose
`Tracker` reports the era probe (`IsEraProbe`, v0.4.0), and are dropped by the
next amendment.

### 7. Verification

Each migrated server is run against three probe clients — legacy only,
dual-era, modern only — and each client against three probe servers — legacy,
dual-era, modern only. The module ships the probes. Real peers are measured
again, with dates and versions, before §5 step 2 and before the first server
migration; a peer whose era changed amends this ADR's table.

## Consequences

- Thirty-two servers, two clients (shell-agent-v2 was archived instead) and two relays change, each in its own
  release. The servers' tool code does not.
- The protocol is implemented once. A defect like the version echo is fixed
  in one place and reaches every consumer through its next release (as with
  pathguard and toml, ADR-022 and ADR-026).
- The relays stop depending on leniency in either direction — the client's
  fallback and the upstream's reading of a missing version header.
- A new lib-series module is one more thing to release in order: module
  first, consumers after, one release each.
- Until a peer's era is measured (Codex, the desktop chat), the fleet does
  not know whether it already depends on legacy fallback there; dual-era
  servers make the answer irrelevant for them.

## Alternatives considered

| Alternative | Why not |
|---|---|
| Update the skeletons in place | The same specification in three copies; the copies have already gone wrong in different places (the version echo in one, an unmet 2025-03-26 requirement in another). Each future revision would be implemented three times again |
| Adopt the official Go SDK (`modelcontextprotocol/go-sdk`) | Brings third-party dependencies into the protocol layer, which in every tool today is standard library only, against the organization's supply-chain rule (standard library, first-party SDKs of the service used, REST); and the tools' own conventions (structured errors, response budgets, work dir) would still sit on top |
| Modern-only | Breaks every legacy client the operator uses today: Codex as last measured, gem-agent and lagent until they migrate |
| Wait for a break | The relays' break is set by GitHub's or a client's schedule, not ours, and one measured connection already rests on a client's leniency |
| Migrate everything at once | Each consumer is its own project and release (ADR-025); a single cut-over would put thirty-seven releases behind one module release with no reference migration first |

## References

- MCP specification 2026-07-28: changelog; `basic/versioning`;
  `basic/transports/stdio` §Backward Compatibility;
  `basic/transports/streamable-http` §Protocol Version Header, §Standard
  Request Headers, §Backward Compatibility; `server/discover`; deprecated
  features registry
- MCP specification 2025-03-26 changelog (JSON-RPC batching) and 2025-06-18
  changelog (its removal)
- ADR-021 (work-dir contract), ADR-022 (pathguard), ADR-025 (change a project
  only from inside it), ADR-026 (toml), ADR-029 (design before implementation)
- knowledge `mcp-server-design`: "A handshake-era `initialize` does not echo
  the requested version back", "Before preparing for the handshake-free MCP
  revision, measure which era each client and server is in"
- The twelve lookup releases of 2026-11-27 (abuse-lookup v0.3.2 … whois-lookup
  v0.2.2)
