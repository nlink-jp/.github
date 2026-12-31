# nlink-jp Organization Conventions

This document defines the development policies and conventions shared across all
repositories in the [nlink-jp](https://github.com/nlink-jp) organization.

Every project must follow these conventions from the start.
Series-level and project-level `CONVENTIONS.md` / `CLAUDE.md` files may extend
these rules but must not contradict them.

## Architecture Decision Records (ADR)

Organization-wide technical decisions are recorded in [`adr/`](adr/).
Non-trivial design decisions and bug-fix strategies are written up as an ADR
(or a project-level design note) and approved **before** implementation starts —
not documented after the fact.

**Which log a record belongs in** (ADR-017) is decided by what it binds, not
by how substantial it is. Ask in order:

1. **Does it change how other projects are built, shipped, or documented** —
   a shared convention, a policy, a series restructure? → this log
   (`adr/NNN-slug.md`, three-digit).
2. **Is it the retirement of a tool in favour of another, or a move of
   responsibility between repositories?** That *fact* is organization-level;
   if the fact is all the record decides, it goes here.
3. **Everything else — including how a successor tool is designed** — goes in
   the project's own log (`docs/{en,ja}/adr/NNNN-slug.md`, four-digit
   numbered per project, mirrored in both languages). A hybrid record that
   both retires a tool and designs its successor keeps the design payload in
   the successor's log; the retirement stays visible here, in the index row
   and the redirect.

Both misplacement patterns have actually happened (nine records, moved out
on 2026-08-03): zip-porter's four internal design records (012–014, 016)
each bound one app, and five skill-design records (007–011) each bound one
skill, the organization-level retirement fact fitting in one index-row
clause. Each followed the record before it — **imitating an existing ADR is
not checking this section.**

Every new record in either log opens with this header table (ADR-017). The
**Binds** field forces the placement question at authoring time: a record in
`adr/` must say `organization`, a record in a project log must name that
project, and a mismatch is visible at a glance. Existing records are not
retrofitted.

```markdown
# ADR-NNN: <title>

| Field | Value |
|-------|-------|
| Status | Proposed / **Accepted** / Superseded / Moved / Withdrawn |
| Date | YYYY-MM-DD |
| Binds | organization — or the project name, in a project log |
| Decision makers | nlink-jp maintainers |
| Triggered by | <what forces the decision now> |
```

Body sections: `Context`, `Decision`, `Consequences`, `Alternatives
considered`, `References` — write Alternatives even when the choice looks
obvious.

Numbers are never reused in either log: a decision that moves leaves a
redirect behind, because release notes and changelogs already link to it.

| ADR | Status | Summary |
|-----|--------|---------|
| [001](adr/001-gemini3-migration.md) | Accepted | Gemini 2.5 → 3 migration plan (defer until GA) |
| [002](adr/002-homebrew-tap-automation.md) | Accepted | Homebrew tap distribution — install notarized release assets, generate formula/cask at release time |
| [003](adr/003-mcp-tactics-skill.md) | Accepted | `mcp-tactics` Skill — cross-cutting selection layer for our MCP servers (selection/ordering only; `get_usage` owns parameters) |
| [004](adr/004-skills-series-umbrella.md) | Accepted | skills-series umbrella restructure — one repository per skill, released as GitHub Release skill zips |
| [005](adr/005-umbrella-standardization.md) | Accepted | Umbrella standardization — one file set (README/CLAUDE/AGENTS/.gitignore), README as the only catalog, enforced by check-org.sh |
| [006](adr/006-skill-validator-vendoring.md) | Accepted | Skill validator vendoring — per-repo copies of `validate-skill.sh` with a canonical in `.github/templates/`, byte-equality enforced by check-org.sh |
| [007](adr/007-service-research-skill.md) | Moved | `service-research` skill design — **moved** to [`service-research` ADR-0001](https://github.com/nlink-jp/service-research/blob/main/docs/en/adr/0001-agentic-research.md) (project-scoped; retires the `product-research` CLI) |
| [008](adr/008-incident-research-skill.md) | Moved | `incident-research` skill design — **moved** to [`incident-research` ADR-0001](https://github.com/nlink-jp/incident-research/blob/main/docs/en/adr/0001-deep-dive-research.md) (project-scoped) |
| [009](adr/009-incident-review-skill.md) | Moved | `incident-review` skill design — **moved** to [`incident-review` ADR-0001](https://github.com/nlink-jp/incident-review/blob/main/docs/en/adr/0001-retrospective-analysis.md) (project-scoped; retires the `ai-ir` / `ai-ir2` CLIs) |
| [010](adr/010-incident-research-ioc-stix.md) | Moved | `incident-research` v0.2 IoC/STIX design — **moved** to [`incident-research` ADR-0002](https://github.com/nlink-jp/incident-research/blob/main/docs/en/adr/0002-ioc-stix-output.md) (project-scoped; retires the `ioc-collector` CLI) |
| [011](adr/011-compliance-review-skill.md) | Moved | `compliance-review` skill design — **moved** to [`compliance-review` ADR-0001](https://github.com/nlink-jp/compliance-review/blob/main/docs/en/adr/0001-two-phase-review.md) (project-scoped; retires the `virtual-reviewer` PoC) |
| [012](adr/012-zip-porter-hardening.md) | Moved | `zip-porter` extraction hardening — **moved** to [`zip-porter` ADR-0001](https://github.com/nlink-jp/zip-porter/blob/main/docs/en/adr/0001-extraction-hardening.md) (project-scoped) |
| [013](adr/013-zip-porter-parallel-compression.md) | Moved | `zip-porter` compression throughput — **moved** to [`zip-porter` ADR-0002](https://github.com/nlink-jp/zip-porter/blob/main/docs/en/adr/0002-parallel-compression.md) (project-scoped) |
| [014](adr/014-zip-porter-zlib-parallel-deflate.md) | Moved | `zip-porter` single-file parallel deflate — **moved** to [`zip-porter` ADR-0003](https://github.com/nlink-jp/zip-porter/blob/main/docs/en/adr/0003-zlib-parallel-deflate.md) (project-scoped) |
| [015](adr/015-knowledge-repository.md) | Accepted | `knowledge` repository — org engineering knowledge base compiled from agent memory (themed bilingual docs); consult-and-feed loop added to Development Policy |
| [016](adr/016-zip-porter-batch-completion.md) | Moved | `zip-porter` batch completion reporting — **moved** to [`zip-porter` ADR-0004](https://github.com/nlink-jp/zip-porter/blob/main/docs/en/adr/0004-batch-completion.md) (project-scoped) |
| [017](adr/017-adr-authoring-conventions.md) | Accepted | ADR authoring conventions — mandatory `Binds` header field, placement decision tree with the real misplacement counterexamples, lesson fed to `knowledge` |
| [018](adr/018-mcp-observability-tiers.md) | Accepted | MCP observability tiers — amends ADR-003 with a fourth tier (target contact from our own IP, `chrome-pilot-mcp`), widens tier 1 to "no external observer", and makes the `get_usage` instruction conditional |
| [019](adr/019-deployment-repositories.md) | Accepted | Deployment repositories are not series members — a repository holding only one operator's config/data for a tool that lives elsewhere joins no umbrella, is exempt from `check-org.sh`, and may be individually owned |
| [020](adr/020-records-repositories.md) | Accepted | Records repositories hold review submissions outside the series taxonomy — organization-owned, private, one immutable dated directory per submission, written in the review's language with no en/ja mirror, exempt from `check-org.sh` |
| [021](adr/021-work-dir-contract.md) | Accepted | The work-directory contract for file-mediated MCP servers — one argument name `work_dir` meaning a directory the **caller** can read back, resolved argument → `_meta["jp.nlink/work_dir"]` → error with no server-owned default; operator allowlists replaced by a fixed credential blacklist; a server whose product is data returns it in the response, capped and counted (the test is what the product is, not how big a response happens to be). §4, §7, §10 amended by 022; §10 amended by 031 (argument decoding, the error, `_meta` and the arch test move into nlink-jp/mcptool); §4 amended 2026-11-30 (the writable check holds on Unix only: `access(2)`, nothing written; off Unix the first write fails instead) |
| [022](adr/022-pathguard.md) | Accepted | One path judgement for the fleet — `nlink-jp/pathguard` (lib-series) holds the list and the comparison (file identity plus disk-style case folding, every link hop), Local vs Outbound policies (uploads refuse secret and credential names anywhere), `CheckBeneath` for the workspace directory; transplanting retired; `check-org.sh` checks consumers are on the latest tag, hold no copy, and the runtimes' list matches; the per-server adapter moved into `mcptool/workdir` (031) |
| [023](adr/023-documentation-not-conjecture.md) | Accepted | Design from the documentation, never from conjecture — read the API's or standard's documentation before designing and observe what it leaves open; a tool that is a protocol endpoint or an OS-facing device writes its state machine against the specifications in Phase 1; machine state (local or remote) is changed only with an announced, working removal — a Security-section rule; learned from the m5-notify-deck withdrawal |
| [024](adr/024-external-contributions.md) | Accepted | Outside contributions — issues first; outside pull requests are read as proposals and the wanted changes re-implemented by the maintainers with credit, not merged as they are; one change per PR, no agent working files, no CI workflows, no third-party dependencies; published as the organization's default `CONTRIBUTING.md` (+ `.ja`) and `PULL_REQUEST_TEMPLATE.md`; forks that publish builds are asked to say they are unofficial, change the app name and bundle identifier, and use distinct versions (added 2026-09-28) |
| [025](adr/025-change-a-project-only-from-inside-it.md) | Accepted | A project is changed only from inside it — work on another project opens an issue instead of editing, committing, writing or numbering an ADR, or rebuilding artifacts there; a plan names such a dependency as an open issue, never as a phase; binds agent sessions (and the sessions they delegate to) as much as people; a measuring tool never changes what it measures; organization decisions are carried out in each project as its own change |
| [026](adr/026-toml-with-nlink-jp-toml.md) | Accepted | TOML is read with `nlink-jp/toml` (lib-series, standard library only, TOML 1.1.0, decode only) in Go and `tomllib` in Python; hand-written config is read strictly — an unknown key is an error naming it, an unknown table is listed with every key beneath it, a removed key is refused by name with its replacement, `AllowUnknownKeys` only for a file shared with other readers; a config error is never a quiet fallback to defaults; `check-org.sh` fails a module requiring BurntSushi/toml or pelletier/go-toml; 27 consumers migrated 2026-11-04 |
| [027](adr/027-mcp-tactics-scope-and-bundled-skills.md) | Accepted | `mcp-tactics` covers the servers its doctrine governs — those where choosing them or ordering their calls changes who can observe an investigation or where its material goes — replacing ADR-003's "MCP servers only" scope; the production servers (voice-studio, video-studio, image-forge) leave and report-studio is not added. A tool's own craft ships as a skill bundled in the tool's repository (skills-series layout, tests pinning it to the server both ways, separate release asset); skills-series holds skills not tied to one tool; placement is decided per piece of content |
| [028](adr/028-release-kit-instead-of-copies.md) | Withdrawn | One release kit instead of copies of `.github/templates/` and the Makefile recipes — withdrawn the day it was accepted as an escalation beyond the task that raised it; ADR-006 and ADR-002 stand; the measurements stay as a record
| [029](adr/029-design-before-implementation.md) | Accepted | Design before implementation — planning is requirements (the RFP) then design: architecture, detailed design and a development plan whose Phase 1 is design, in the repository in both languages, checked against the requirements by an independent pass and approved before any production code; implementation follows the design and a finding outside it is a design change request; every independent pass is bounded before it starts (reference, count, stop; default one pass plus one over the fix diff); applies to new and in-flight `_wip` projects; learned from mail-dissect |
| [030](adr/030-mcp-dual-era-protocol-module.md) | Accepted | MCP 2026-07-28 — every in-house server, client and relay is dual-era (legacy `initialize` and modern per-request `_meta`); the protocol layer lives in one standard-library module in lib-series (server side and client side, incl. HTTP headers and `x-mcp-header`); legacy versions 2025-11-25 / 2025-06-18 / 2024-11-05 (not 2025-03-26), modern 2026-07-28; Roots, Sampling, Logging, subscriptions, tasks and multi round-trip not adopted; order: module → relays → clients → servers, each in its own work (ADR-025); `check-org.sh` checks consumers are on the module and handle no handshake themselves. §1–§2 amended 2026-11-27: relays pass their client's era through, adding only what an HTTP client must; §6 amended 2026-11-28: the check reads the code that ships and test programs outside `_test.go`, names ten peer stand-ins by file, and fails another MCP protocol layer; §2 and §6 amended by 031: the conventions live in nlink-jp/mcptool, the module version is a floor rather than the newest tag, and no line of shipping code is named (the relays' lines went 2026-11-29) |
| [031](adr/031-mcp-tool-conventions-module.md) | Accepted | MCP tool conventions in one lib-series module — argument decoding (declared names, exact case, refused by name), structured tool errors, results, `_meta` and the `work_dir` adapter over pathguard, serving with a stdout guard and a shutdown phase that drains background work, the `check_job` job manager (panics recorded as failures) and the test helpers, which the 32 servers had transplanted (ADR-021 §10 amended); nlink-jp/mcp keeps the protocol only; module versions are floors raised only for a fix every consumer must have (ADR-030 §6 amended), no line of shipping code is named; every server migrates in its own release; `check-org.sh` checks the floors and that no `ToolServer` is built outside the conventions module |

---

## Starting a New Project

A new project must go through three phases before writing production code:
**Plan → Scaffold → Develop**. Planning has two parts, **requirements** (the
RFP, items 1–7 below) and **design** (three documents, verified and approved —
ADR-029). Skipping either leads to rework, inconsistent structure, and
integration issues that are expensive to fix later.

### Phase 1: Planning

Before any code is written, produce and get sign-off on the requirements
below, then on the design ([Design](#design)).

1. **Problem statement** — What problem does this tool solve? Who is the user?
   One paragraph is enough. If the scope cannot be explained concisely, it is
   too broad.

2. **Functional specification** — Define the tool's interface:
   - Commands and flags (CLI tools) or API surface (libraries)
   - Input/output formats (stdin/stdout, files, JSON schema)
   - Configuration method (config file, env vars, flags)
   - External dependencies (APIs, services, credentials)

3. **Design decisions** — Document non-obvious choices:
   - Why this language/framework?
   - What existing tools does it complement? (e.g. swrite works with stail and slack-router)
   - What is explicitly out of scope?
   - **What role managed by the OS does it take on, if any?** A device that
     becomes a keyboard, an audio device or an input method inherits the OS's
     behaviour for that role — automatic reconnection, setup assistants,
     system lists, the role's own specification. List what comes with the role
     and decide whether the main purpose needs it (ADR-023).
   - **Does it need guidance beyond its `get_usage`?** A tool's own craft is a
     skill bundled with the tool, planned as part of it — not a separate
     skills-series project (ADR-027, §Skill bundled with a tool).

4. **Development plan** — Break the work into phases with milestones:
   - Phase 1: design — architecture, detailed design, development plan;
     verified and approved ([Design](#design))
   - Phase 2: core functionality + tests
   - Phase 3: additional features
   - Phase 4: documentation, polish, release
   - Identify which phases can be reviewed independently.

5. **Required API scopes / permissions** — For tools that integrate with
   external services (Slack, Splunk, Google Cloud, etc.), enumerate all required
   OAuth scopes, API permissions, or IAM roles **at design time**. Discovering
   a missing scope at runtime is a preventable error.

6. **Series placement** — Decide which umbrella series the project belongs to.
   Every project must belong to exactly one series:

   | Series | Scope |
   |--------|-------|
   | cli-series | Interactive CLI clients for external services (user-authenticated) |
   | chatops-series | Slack ChatOps automation and monitoring tools (bot-authenticated) |
   | cybersecurity-series | AI-augmented security tools (threat intel, IR, risk assessment) |
   | lab-series | Experimental projects under active development |
   | lib-series | Shared libraries consumed by tools in other series |
   | lite-series | Local-first LLM interaction and pipeline tools |
   | skills-series | Claude Code Skills for development process automation (ADR-004 layout) |
   | util-series | Pipe-friendly data transformation and processing CLIs |

   If none of the existing series is a good fit, discuss whether a new series
   is warranted before creating one.

   **Exception — deployment repositories.** A repository that holds only one
   operator's configuration and accumulated data for a tool living elsewhere,
   ships nothing, and has no version is a *deployment repository*: it joins no
   series, appears in no catalogue, is not inspected by `check-org.sh`, and may
   be owned by an individual. See
   [ADR-019](adr/019-deployment-repositories.md) for the full definition and
   the test that distinguishes one from a project.

   **Exception — records repositories.** A repository that holds only review
   submissions about the organization's tools — the documents as handed to the
   reviewers and the status of their findings — ships nothing, and has no
   version is a *records repository*: it joins no series, appears in no
   catalogue, is not inspected by `check-org.sh`, is organization-owned and
   private, and is written in the review's language with no en/ja mirror.
   See [ADR-020](adr/020-records-repositories.md) for the definition, the
   immutable-snapshot rule, and the test that distinguishes one from a
   project.

7. **External platform constraints** — If the tool integrates with external
   platforms (Slack, AWS, GCP, etc.), investigate their API limitations,
   rate limits, and UI rendering constraints **before** implementing.
   Discovering a platform limitation during development leads to rework.

   **A tool that plays a role in a protocol or appears to an OS as a device or
   service** (Bluetooth, USB/HID, a network protocol, …) also settles, before
   implementing, from the documents themselves: the governing specifications
   and the host OS's documented expectations for a thing of its kind, and its
   externally visible behaviour as a **state machine** — state × event → what
   the OS and the user see — each row citing its source. By default it behaves
   like an ordinary device or service of its kind; every deviation carries a
   reason. The owner reviews the state machine before implementation starts,
   and what the user sees (screens, prompts, messages) is derived from the
   state, never from the mechanism behind it.

   Why (2026-09-25): m5-notify-deck, a Bluetooth sub-display, was withdrawn
   after two days that did not converge. Its pairing and advertising were
   built by trial on the device instead of from the Bluetooth specifications;
   it showed up in the Mac's lists while refusing to pair, asked for a PIN it
   never displayed, and told the user to delete "its" entry on the Mac. The
   state machine written against the specifications came 30 hours in and
   showed the deviations within hours (ADR-023).

The requirements can be lightweight (a GitHub issue, a markdown file, or a
conversation summary) — the format matters less than the content. The design
is not a summary: it is three documents in the repository.

#### Design

After the requirements are signed off, and before scaffolding or any
production code, write three documents in the repository, mirrored in
`docs/en/` and `docs/ja/` (ADR-029):

- **Architecture (conceptual design)** — the components and how data flows
  between them; which component carries each requirement; each component's
  contract (what it returns and what it does not); what is out of scope; the
  non-obvious decisions with their alternatives.
- **Detailed design** — per component: inputs, outputs, the procedure,
  bounds, error and hostile-input handling, and the test design, including
  what decides a test's expected result.
- **Development plan** — the order of work and each step's completion
  criteria. Its Phase 1 is this design; core implementation is Phase 2.

The documents are proportional to the tool — a page each for a small one —
but never absent. A measurement the design rests on (Phase 0) comes before the
design, not instead of it.

The design is checked by an independent pass against the requirements
([Verify with an independent pass](#verify-with-an-independent-pass)) and
approved by the maintainer. Implementation starts after that approval.

Why (2026-11-08): mail-dissect went from its RFP to code seven minutes after
a "plan" that was a table of build steps. What to read and how far was then
decided in the triage of review rounds, each finding becoming a design change
and each change bringing the next round's regressions; six rounds did not
converge and the project was judged unrecoverable. In 2026-04 the organization
wrote architecture, detailed design and a development plan before the code;
the step was never in these rules, and it disappeared by 2026-10 (ADR-029).

### Phase 2: Scaffolding

Create the repository with the correct structure **before** writing business
logic. This ensures org conventions are embedded from the start, not patched
in later.

#### Working directory: `_wip/`

New projects must be developed in the organization root `_wip/` directory,
**not** directly inside an umbrella series directory.

```
nlink-jp/                    ← organization root (workspace)
├── _wip/
│   └── <tool-name>/         ← develop here until ready for integration
├── util-series/
├── cli-series/
└── ...
```

**Why:** Adding a submodule to an umbrella repo requires the target path to be
empty. If you develop directly inside `util-series/<tool-name>/`, you must
`rm -rf` the working copy before running `git submodule add` — risking loss of
uncommitted work. Developing in `_wip/` eliminates this dangerous step entirely.

**Workflow:**

1. Create the project directory under `_wip/`:
   ```bash
   mkdir -p _wip/<tool-name>
   cd _wip/<tool-name>
   git init
   ```
2. Scaffold and develop following the conventions below.
3. When the project is ready for integration, create the remote repository and
   push:
   ```bash
   gh repo create nlink-jp/<tool-name> --public --source=. --push
   gh api -X PUT /repos/nlink-jp/<tool-name>/subscription -F subscribed=true
   ```
   The explicit watch is required: GitHub sunset automatic watching in
   May 2025, so a newly created repository is otherwise never watched and
   external issues/PRs would arrive silently.
4. Add the project as a submodule in the appropriate umbrella repo:
   ```bash
   cd <umbrella-series>/
   git submodule add https://github.com/nlink-jp/<tool-name>.git
   git commit -m "chore: add <tool-name> submodule"
   git push
   ```
   This clones a fresh copy from the remote — no file conflicts.
5. After confirming the submodule works, check that the `_wip/` copy holds
   nothing unpushed:
   ```bash
   git -C _wip/<tool-name> status --short
   git -C _wip/<tool-name> log --oneline origin/main..HEAD
   ```
   Then the maintainer removes `_wip/<tool-name>` (see
   [Deleting files](#deleting-files)).

> **Rule:** Never develop new projects directly inside an umbrella series
> directory. Always use `_wip/` as the staging area.

#### Go project scaffold

```
<tool-name>/
├── main.go                  ← package main, calls cmd.Execute()
├── cmd/
│   └── root.go              ← cobra root command
├── internal/                ← private packages
├── Makefile                 ← see template below
├── .gitignore               ← see template below
├── go.mod
├── docs/
│   ├── en/                  ← English docs (no language suffix)
│   └── ja/                  ← Japanese docs (*.ja.md suffix)
├── README.md
├── README.ja.md
├── CHANGELOG.md
├── LICENSE
├── CLAUDE.md                ← project-specific rules for AI agents
└── AGENTS.md                ← project summary, build commands, structure, gotchas
```

#### Python project scaffold (uv)

```
<tool-name>/
├── src/
│   └── <package_name>/      ← source package (underscore, not hyphen)
│       ├── __init__.py
│       └── ...
├── tests/                   ← pytest test directory
│   └── test_*.py
├── pyproject.toml           ← with [project.scripts] entry point
├── uv.lock
├── .python-version
├── Makefile                 ← see template below
├── .gitignore               ← see template below
├── docs/
│   ├── en/                  ← English docs (no language suffix)
│   └── ja/                  ← Japanese docs (*.ja.md suffix)
├── README.md
├── README.ja.md
├── CHANGELOG.md
├── LICENSE
├── CLAUDE.md
└── AGENTS.md
```

#### GUI app scaffold

For desktop `.app`-bundle projects (Wails, Tauri, Swift SPM), the
shape is framework-specific — Wails keeps its Go source under
`app/`, Tauri keeps the Rust crate under `src-tauri/`, Swift uses
`Package.swift` at the project root. What's **shared across all
three** is the signing wiring: a `scripts/` directory at the project
root holding the codesign and notarize scripts, and a `Makefile`
that calls them. See the dedicated
[**§Code Signing → Starting a new GUI app**](#starting-a-new-gui-app)
section below for the step-by-step scaffolding, including
framework-specific Makefile templates and reference projects.

#### Skill project scaffold (skills-series)

Skills follow ADR-004: **repository = skill**, with the skill content in a
`<skill-name>/` subdirectory that is the distribution boundary — `make
package` ships exactly that directory, so repo scaffolding can never leak
into the artifact.

```
<skill-name>/                ← repository (github.com/nlink-jp/<skill-name>)
├── <skill-name>/            ← the skill itself (the only thing that ships)
│   ├── SKILL.md             ← frontmatter `name:` must equal the directory
│   │                          name — the directory name is the slash command
│   └── ...                  ← references / scripts the skill instructs with
├── tests/
│   └── validate-skill.sh    ← vendored copy of .github/templates/ (ADR-006)
├── Makefile                 ← see template below
├── .gitignore               ← `dist/` and `.DS_Store` only
├── README.md
├── README.ja.md
├── CHANGELOG.md
├── LICENSE
├── CLAUDE.md
└── AGENTS.md
```

- `tests/validate-skill.sh` is a **vendored copy** of
  `.github/templates/validate-skill.sh`, kept **byte-identical** —
  `check-org.sh` (check 10b) fails on any drift. To change the validator,
  edit the canonical template and re-vendor into every skill repo. Never
  edit a repo's copy in place.
- Repo-specific tests (e.g. `meeting-notes` runs
  `python3 tests/run-script-tests.py` for its bundled scripts) are added as
  extra commands under the Makefile `check` target — the vendored validator
  stays untouched.
- Scaffold new skill repos from `rfp` as the reference shape (update every
  copied field — see the AGENTS.md rule in the Scaffold checklist).
- No `docs/` split and no binaries: the skill's own Markdown *is* the
  product; distribution is a GitHub Release zip whose root is the skill
  folder (see §Release Checklist).
- **Document the app's own install route first.** A reader on Claude Desktop
  or claude.ai registers the zip through the app (Customize → Skills); telling
  them to unzip into `~/.claude/skills/` sends them down the least usable
  path, and it is the path that breaks when the layout changes. Lead the
  README's Installation section with the app, keep the manual unzip as the
  fallback, and describe `make install` as what it is — the development loop,
  which now installs the built zip so it exercises the same artifact.

#### Makefile template (Skill)

```makefile
SKILL   := <skill-name>
VERSION ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo dev)
DEST    ?= $(HOME)/.claude/skills

.PHONY: install uninstall check test package clean

# Install what a user installs. Building the zip and unpacking *that* means a
# packaging defect breaks the developer's own install instead of reaching a
# release unnoticed — copying the source tree exercises a path no user takes.
# The removal matters too: copying over a previous install leaves behind files
# that have since been renamed or deleted.
install: package
	@rm -rf "$(DEST)/$(SKILL)"
	@mkdir -p "$(DEST)"
	@unzip -q "dist/$(SKILL)-$(VERSION).zip" -d "$(DEST)"
	@echo "installed from dist/$(SKILL)-$(VERSION).zip -> $(DEST)/$(SKILL)"

uninstall:
	@rm -rf "$(DEST)/$(SKILL)"
	@echo "removed: $(DEST)/$(SKILL)"

check:
	@./tests/validate-skill.sh

test: check

# The zip root is the skill folder itself — the layout claude.ai accepts
# and the one that unzips cleanly into ~/.claude/skills/ (ADR-004).
package: check
	@rm -rf dist
	@mkdir -p dist
	@zip -qr "dist/$(SKILL)-$(VERSION).zip" "$(SKILL)" -x '*.DS_Store'
	@echo "packaged: dist/$(SKILL)-$(VERSION).zip"

clean:
	@rm -rf dist
```

Repo-specific tests are appended to the `check` recipe as extra lines
(e.g. `@python3 tests/run-script-tests.py`). If the skill bundles Python
scripts, also exclude `-x '*__pycache__*'` in the `package` recipe.

#### Skill bundled with a tool

A skill whose content is **one tool's craft** — how to prepare input for it,
choose among its options, act on what it reports, and hand work into and out
of it — lives in that tool's repository, not in skills-series (ADR-027).
`get_usage` stays the call contract and keeps the minimum a client without
the skill needs; the skill builds on it and does not restate it. Add one
only when the tool has craft beyond its `get_usage`.

Decide placement per piece of content, not per request: what is this tool's
craft goes with the tool; what is not (writing a report in general, say) is a
skills-series question. Whether the tool belongs in `mcp-tactics` is a
separate test — only when choosing it, or the order of its calls, changes who
can observe an investigation or where its material goes.

The skill sits where a skills-series repository keeps its own, so one layout
holds for every repository that ships a skill:

```
<tool>/
├── <skill-name>/SKILL.md       ← frontmatter `name:` equals the directory
├── tests/validate-skill.sh     ← the organization's skill validator (ADR-006)
└── ...                         ← the tool, and its tests that pin the skill
```

- **The tool's tests hold the skill to the server in both directions.** Every
  tool, error or warning code and directive the skill names exists in the
  server — taken from the server's own registrations where it has them, not
  from a hand-copied list — and every retired name is held absent. A
  presence-only test let a retired argument survive in eight files of
  voice-studio-mcp's skill.
- **`make test` runs `tests/validate-skill.sh`** (frontmatter, links, the
  1,024-character description limit); check 10b keeps the copy
  byte-identical, as in skill repositories. Do not move the copy elsewhere:
  it takes the parent of its `tests/` as the repository root.
- **Ship it as a separate release asset**, not inside the binary's zip. The
  README's Installation section tells each caller the tool declares how to
  install the skill: the app's skill registration for Claude, the runtime's
  own skill directory for gem-agent and lagent. A `make install-skill`
  installs the built package, never a copy of the source tree.
- The organization catalog lists the skill as part of its tool.

#### Makefile template (Go)

```makefile
BINARY  := <tool-name>
VERSION ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo "dev")
LDFLAGS := -ldflags "-X main.version=$(VERSION)"
DIST_DIR := dist

.PHONY: build build-all test clean

build:
	@mkdir -p $(DIST_DIR)
	go build -trimpath $(LDFLAGS) -o $(DIST_DIR)/$(BINARY) .

build-all:
	@mkdir -p $(DIST_DIR)
	CGO_ENABLED=0 GOOS=linux   GOARCH=amd64 go build -trimpath $(LDFLAGS) -o $(DIST_DIR)/$(BINARY)-linux-amd64   .
	CGO_ENABLED=0 GOOS=linux   GOARCH=arm64 go build -trimpath $(LDFLAGS) -o $(DIST_DIR)/$(BINARY)-linux-arm64   .
	# darwin is arm64-only (no amd64, no universal — see §Release Archive Standard)
	CGO_ENABLED=0 GOOS=darwin  GOARCH=arm64 go build -trimpath $(LDFLAGS) -o $(DIST_DIR)/$(BINARY)-darwin-arm64  .
	CGO_ENABLED=0 GOOS=windows GOARCH=amd64 go build -trimpath $(LDFLAGS) -o $(DIST_DIR)/$(BINARY)-windows-amd64.exe .

test:
	go test ./...

clean:
	rm -rf $(DIST_DIR)
```

#### `.gitignore` template (Go)

```gitignore
# Build artifacts
dist/

# Go
*.test
*.out

# Credentials
.env

# macOS
.DS_Store

# Editor
.idea/
.vscode/
*.swp
*.swo
```

#### Makefile template (Python)

```makefile
.PHONY: test lint format build clean

test:
	uv run pytest tests/ -v

lint:
	uv run ruff check src/ tests/
	uv run ruff format --check src/ tests/

format:
	uv run ruff check --fix src/ tests/
	uv run ruff format src/ tests/

build:
	uv build --out-dir dist/

clean:
	rm -rf dist/ .pytest_cache .ruff_cache
```

#### `.gitignore` template (Python)

```gitignore
# Build artifacts
dist/

# Python
__pycache__/
*.py[cod]
*.pyo
*.egg-info/

# Virtual environment
.venv/

# Test / lint cache
.pytest_cache/
.ruff_cache/
.mypy_cache/
.coverage
htmlcov/

# Credentials
.env
.env.*

# Local deployment overrides
*.local.yaml
*.local.toml
*.local.json

# macOS
.DS_Store

# Editor
.idea/
.vscode/
*.swp
*.swo
```

#### Scaffold checklist

**Repository structure (Go):**

- [ ] `main.go` is at the project root (not `cmd/<name>/`)
- [ ] `Makefile` `build` target outputs to `dist/`
- [ ] `.gitignore` contains `dist/` and nothing else for build artifacts
- [ ] `go.mod` module path is `github.com/nlink-jp/<tool-name>`
- [ ] the CLI answers **`--version`** as well as any `version` subcommand, with
      identical output and a test pinning both (a Homebrew formula's `brew test`
      runs `--version` — see §Homebrew Tap Distribution)
- [ ] every tracked `.go` file is what `gofmt` writes. `check-org.sh` (check 21)
      fails a repository holding one it would rewrite (`testdata/`, `vendor/`,
      `third_party/` and `node_modules/` aside); fix with `go fmt ./...` from each
      module, never `gofmt -w .` (§Recursive rewrites). golangci-lint v2 checks
      formatting only when `.golangci.yml` lists gofmt under `formatters: enable:`;
      a repository that wants `make check` to catch it too enables it there

**Repository structure (Python):**

- [ ] Source code is in `src/<package_name>/` layout
- [ ] `tests/` directory exists with at least one test file
- [ ] `Makefile` has `test`, `lint`, `build`, `clean` targets
- [ ] `pyproject.toml` has `[project.scripts]` entry point
- [ ] `.python-version` specifies the minimum Python version
- [ ] `.gitignore` contains `dist/` and standard Python exclusions

**Repository structure (GUI `.app` projects):**

- [ ] `scripts/codesign-darwin-app.sh` and `scripts/notarize-darwin-app.sh`
      copied verbatim from `nlink-jp/.github/templates/` (executable bits set)
- [ ] For WebKit-based frameworks (Wails / Tauri):
      `scripts/entitlements.plist` copied from
      `templates/entitlements-wails.plist` and **not** modified unless the
      app needs additional entitlements
- [ ] `Makefile` `package` target produces a stapled, distributable
      bundle: a zipped `.app` named `<name>-v<version>-darwin-arm64.zip`
      (no `.dmg` — see §Release Archive Standard)
- [ ] `make package` passes `spctl --assess` with
      `source=Notarized Developer ID` — the only release-gate that matters
- [ ] README documents the signed/notarized state (see
      [Starting a new GUI app](#starting-a-new-gui-app) step 6)
- [ ] No `signingIdentity`, team ID, key ID, or `.p8` path in any committed file

**Repository structure (Skill):**

- [ ] Skill content lives in `<skill-name>/` with `SKILL.md` directly inside;
      frontmatter `name:` equals the directory name (the directory name is
      the slash command)
- [ ] `tests/validate-skill.sh` vendored **byte-identical** from
      `.github/templates/validate-skill.sh` (executable bit set — ADR-006;
      check-org check 10b enforces this)
- [ ] Repo-specific tests, if any, hooked into the Makefile `check` target
      (never into the vendored validator)
- [ ] `make check` passes
- [ ] `make package` produces `dist/<skill>-vX.Y.Z.zip` with the skill folder
      at the zip root — unzip and verify `<skill>/SKILL.md` is directly
      inside (ADR-004; no README or repo scaffolding in the zip)
- [ ] `.gitignore` contains `dist/` (and `.DS_Store`)

**Formatter hooks (any language — only if the project wants one):**

- [ ] A `fmt` target lands **in the same commit as the formatter's configuration**
      (`.swift-format`, `.prettierrc`, `[tool.ruff]` in `pyproject.toml`, …). `go fmt`
      needs none. A formatter with no pinned configuration applies the tool's own
      defaults to the whole tree
- [ ] `make fmt` on a clean checkout produces **no diff** — run it once before
      committing the target. A target that has never been run is not known to be safe
- [ ] Adding a formatter to an **existing** codebase comes with the one-time `style:`
      commit that brings the tree in line, and the size of that diff is measured
      first: configuration cannot always reproduce hand-formatted code. (A Swift
      repo's `fmt` target, scaffolded without a `.swift-format` and never run, rewrote
      all 39 files from 4-space to 2-space the first time it was used; no swift-format
      configuration brought that repo below 54 changed lines, so the target was
      removed rather than pinned)

**Documentation:**

- [ ] `README.md` and `README.ja.md` created with at least description and installation
- [ ] `CHANGELOG.md` created with `## [0.1.0]` section
- [ ] `CLAUDE.md` created with project-specific rules for AI agents
- [ ] `AGENTS.md` created with: project summary, build/test commands, key directory
      structure, gotchas, and module path — must describe **this** project
      (never copy another project's `AGENTS.md` without updating all fields)

**Organization integration:**

- [ ] Project developed in `_wip/<tool-name>/`, **not** inside an umbrella series directory
- [ ] Repository created under `nlink-jp` organization
- [ ] Repository is **public** (not private) unless there is a documented reason
- [ ] Repository **About** configured: description and topics set (see [Repository About](#repository-about))
- [ ] Repository **watched** (`gh api -X PUT /repos/nlink-jp/<tool-name>/subscription -F subscribed=true`) — auto-watch no longer exists
- [ ] Repository pushed from `_wip/` to remote before submodule integration
- [ ] Repository added as submodule to the appropriate series umbrella repo
- [ ] Series umbrella `.gitmodules` entry uses `https://github.com/nlink-jp/<tool-name>.git`
- [ ] Umbrella repo submodule pointer committed and pushed
- [ ] `_wip/<tool-name>/` removed after submodule integration confirmed
- [ ] `nlink-jp/.github/profile/README.md` updated if the tool is user-facing
- [ ] `check-org.sh` passes after all integration steps

### Phase 3: Development

Only after the requirements and the design are approved and the scaffold
passes `check-org.sh`, begin writing production code. Follow the
[Development Policy](#development-policy) below for all implementation work.

**Implementation follows the design.** A change of design is made in the
design documents and approved before the code changes. A review finding that
asks for behaviour the design does not define is a design change request, not
a defect: it goes to the maintainer, and by default it is recorded as out of
scope (ADR-029).

---

## Development Policy

### Consult and feed the knowledge base

The organization's engineering lessons live in
[`nlink-jp/knowledge`](https://github.com/nlink-jp/knowledge) — themed bilingual
documents compiled from real incidents (ADR-015). The loop is mandatory, not
best-effort:

- **Consult before building — per decision, not per project.** A single read
  at kickoff does not survive to the decisions that follow it; the trigger is
  **every design decision and every mechanism newly adopted mid-project** (a
  window class, a persistence scheme, a distribution step, …):
  - search the knowledge base and the workspace memory **by the mechanism's
    name** (NSPanel, notarize, reload, cask, …) and read every hit before
    writing code;
  - when porting from a reference project, read its `CLAUDE.md` and
    `AGENTS.md` **in full, first** — that is where its traps live; the code
    alone does not carry them;
  - after consulting, **name which entries constrain the design at hand** — a
    lesson read but not applied is the expensive failure mode.

  Why (2026-09-01): one session shipped two GUI defects whose preventions were
  already recorded — a resizable-panel workaround was built and scrapped
  before finding the documented NSPanel precedent, and a click-away bug
  shipped although its fix was in an entry read during that very migration.
  Knowledge existed both times; retrieval at the decision point did not.
- **Feed back what you learn.** When work surfaces new reusable engineering
  knowledge — an incident, a non-obvious workaround, a pattern worth repeating —
  contribute it to `nlink-jp/knowledge` as part of completing that work, not
  deferred. Entries follow **symptom → why → how to apply**, Japanese authored
  first with English in the same commit, and pass the sanitization gate (no
  environment-specific values, no personal names). **Each claim says how it is
  known** — measured, read in a source, or inferred — and a behaviour that was
  not observed is never written as an instruction (ADR-023: an inferred
  pairing-refusal method was published as a how-to and had to be corrected).

### Design from the documentation, not from conjecture

Development that uses an API or a standard **always checks that API's or
standard's documentation first** — the specification, the API reference, the
platform's guidelines — and names what the design relies on. Design and
implementation never proceed on conjecture.

- **What the documentation leaves open is observed, not guessed.** Where the
  documentation is silent, or it is uncertain whether an implementation
  behaves as documented — a library's defaults, a stack's callbacks, an OS's
  reactions — observe it on the real system with the actual events logged
  before relying on it. Reading source code yields a hypothesis, not a fact —
  above all when a security property rests on it.
- **A test names the mechanism it observes** and rules out any other mechanism
  that would produce the same observation (knowledge, testing: "A gate that
  cannot name the layer it observes has only proved the layer below"; "When
  two defences cover one failure, an observation explained by either is
  evidence for neither").

Why (2026-09-25): m5-notify-deck refused pairing outside its pairing window
through a BLE library callback — a behaviour inferred from reading the library
and never observed. The library in fact asks every connecting central to pair
(a default nobody had read), the stack then accepts without calling the
callback, and any Mac that connected got a PIN prompt. The release gate passed
the refusal because the PIN was never displayed and unencrypted links were
dropped after 10 s — another defence producing the same observation. The
Bluetooth specifications were read only after the maintainer asked for them
(ADR-023).

### Change a project only from inside it

A repository is changed only by work done in that repository — its own session
or working context, under its own conventions, ADR log, tests and release
cadence, decided by its owner (ADR-025). Work whose purpose is another project
does not change it, however close the checkouts are:

- **From outside, a need is an issue.** Work on one project that needs
  something from another repository opens an issue there — what is needed,
  why, the evidence, optionally a proposed change — and stays within its own
  boundary: it designs around the absence or waits. Its plan names the
  dependency as an open issue, **never as a phase of its own plan**.
- **Changing a project** means code, documentation, ADRs (a new record, a
  number taken, an existing record's text), record and output formats,
  configuration, `dist/` artifacts, branches, tags and commits. Reading another
  project to understand it remains fine.
- **People and agent sessions alike.** A session delegated by another carries
  the delegating work's project boundary; being handed a task does not widen
  what it may change.
- **A measuring tool never changes what it measures.** What the subject does
  not record is reported as not recorded; wanting it to record more is an issue
  on the subject.
- **Organization decisions are carried out inside each project** — one
  repository at a time, with its own commit and release. The umbrella pointer
  update after a release is part of the release process and is unchanged.

Why (2026-10-29): the plan for a new tool, agent-activity-lens, contained a
"Phase 0" that added a transcript record to gem-agent and lagent. Once the plan
was approved, the sessions building the tool wrote and numbered ADRs in both
projects' logs, edited existing ADRs, changed code and documentation, committed
on `main` minutes after the owner's releases and rebuilt their `dist/`. Both
repositories were reset, and the tool was cancelled.

### Verify with an independent pass

The author's own knowledge-base read is not the last line of defense — the
consult norm above still relies on the same mind that produced the design.
Once a design is fixed, and once an implementation is complete (at the
latest before its release), have an **independent reviewer with fresh
context** check it:

- **Design verification**: a reviewer (typically a sub-agent) checks the
  design against the requirements with fixed questions — does every
  requirement map to a component, and every component to a requirement,
  nothing missing and nothing beyond? For each component, are its inputs,
  outputs, bounds, failure and hostile-input handling, and test oracles
  decided? — and cross-checks it against the knowledge base, the workspace
  memory, and the reference projects' `CLAUDE.md`/`AGENTS.md` ("which recorded
  lesson does this violate?"), reporting each finding with the requirement or
  entry cited and the affected location.
- **Specification verification**: a design that implements a protocol role
  or builds on an external API is also checked against the fetched
  specification or reference and the platform's guidelines. The knowledge base
  cannot contain a premise nobody has tested (ADR-023).
- **Implementation verification**: a review pass over the change (the
  code-review tooling or a reviewer agent) before release, checking the
  implementation against the detailed design. A reviewer may attack the work,
  but against the contract the design states. Findings are triaged by the
  author, never auto-applied: non-conformance (fix), design gap (a design
  change request — [Phase 3](#phase-3-development)), out of scope (record).
- **Every pass is bounded before it starts** (ADR-029). The brief states what
  is checked against what, how many passes there will be, and when to stop.
  The default for an implementation is one pass before release and one pass
  over the fix diff only. A third pass needs the maintainer's go-ahead with a
  reason. A high finding in the fix-diff pass sends the work back to the
  design, not into another round of patches.
- Checks that only a human can perform stay human: GUI panel contents are
  verified on real hardware by a person, as before.

Why (2026-09-02): the consult-at-decision-point norm was itself introduced
after defects shipped despite the relevant entries having been read — the
author's self-check is structurally weak against "read but not applied". A
verifier whose only job is cross-checking has no design to be attached to.

### Security first

- Treat security as a design constraint, not an afterthought.
- Never store credentials in source code.
- Validate inputs at system boundaries (user input, external APIs, file I/O).
- Keep dependencies up to date; run vulnerability scanners as part of the quality gate.
- Read TOML with `github.com/nlink-jp/toml` in Go and `tomllib` in Python, and
  read hand-written config strictly: an unknown key is an error that names it,
  a removed key is refused by name with what replaces it, and a config error is
  never a quiet fallback to defaults (ADR-026).
- Never change a machine's state — registrations, permissions, system settings,
  on this machine or a borrowed one — without announcing it and a checked
  removal; see [Machine state is borrowed](#machine-state-is-borrowed).
- See [Security](#security) for specifics.

### Design and implement for testability

- Structure code so that units can be tested in isolation.
- Inject dependencies; avoid package-level globals that cannot be replaced in tests.
- Prefer pure functions and small, focused types.

### Build small, fix small

- Prefer small, composable units over large monolithic ones.
- When fixing a bug, make the smallest change that addresses the root cause.
- Do not refactor, reformat, or improve unrelated code in the same change.

**Root cause before patch.** A bug fix starts by naming the cause, not the
symptom. When review findings recur in kind — three of a kind, or one that
comes back after a fix — stop fixing instances: classify the findings, name
the root cause, close the class structurally, and pin it with a test that
names the class. A symptomatic patch is acceptable only as a stopgap whose
root cause and closing plan are written down (ADR or issue). "Smallest
change" bounds the diff, not the analysis.

**Stop on-device iteration at the second fix.** When a behaviour seen on real
hardware — connection, pairing, reconnection, … — needs a second fix in the
same area, stop patching and return to the design: the state machine and the
specification (Phase 1 item 7). Symptoms on a device rarely look alike, so
"three of a kind" does not fire in time. A test procedure that makes the owner
repeat manual steps is itself a sign of a design problem (ADR-023).

**Reviewers observe; contributors decide.** A reviewer's finding is local by
nature and is evidence, not a fix. The contributor takes the fact — the
reproduced behaviour — and decides the remedy from the design, never by
merging the reviewer's proposed change as written. A finding that is not
adopted is recorded with its reason (in the ADR or the review response);
silently dropping one is as much an abdication as merging one.

### Implement code and tests together

- Tests are not optional or deferred — write them alongside the implementation.
- A feature is not complete until it has tests.
- Tests must cover the happy path and the relevant failure modes.

### Update documentation and code together

- Documentation drift is a bug.
- When behaviour changes, update `README.md`, `docs/`, and any affected translations
  in the same commit or PR.
- Japanese translations must be kept in sync with every English change.
`check-org.sh` enforces the pairing: a document with no counterpart, or a
Japanese document without the `.ja.md` suffix, is a failure. A document filed
outside `docs/en` and `docs/ja` is a warning — the text is there, only its
place is wrong — so a repository that pairs correctly can still be green while
the layout is worked through.

### Documentation structure

Project root:
- `README.md` — English (canonical, displayed by GitHub)
- `README.ja.md` — Japanese (root-level special case, `.ja.md` suffix)

Additional documents (design docs, RFP, reference manuals, evaluation guides):
- `docs/en/*.md` — English, **no language suffix**
- `docs/ja/*.ja.md` — Japanese, **`.ja.md` suffix**

Do NOT duplicate root READMEs into `docs/en/` or `docs/ja/`.
Do NOT use a flat `docs/design/` directory — always separate by language.

**A move is not finished until the links that point at the moved file are
followed.** Each language's reader is sent to their own side: `README.md` and
`CHANGELOG.md` link `docs/en/…`, `README.ja.md` links `docs/ja/…`. Moving
documents and leaving the references behind left 55 dead links across 6
repositories — several in release entries, where the link is the only route to
the record. `check-org.sh` resolves every relative markdown link in a tracked
`.md`/`.toml` file and fails on the ones that do not exist, so run it after any
documentation move.

### Make small commits

- Each commit should represent one logical change.
- Mixing features, fixes, and refactors in one commit makes history hard to read
  and reverts risky.
- Commit message format: `<type>: <imperative short description>`
  — common types: `feat`, `fix`, `docs`, `chore`, `security`, `test`, `refactor`.

### Outside contributions

Contributors see [`CONTRIBUTING.md`](CONTRIBUTING.md) and
[`PULL_REQUEST_TEMPLATE.md`](PULL_REQUEST_TEMPLATE.md), which this repository
serves as the organization's default community health files (ADR-024): issues
first, one change per pull request, the whole test suite run and passing, a
note on how it was checked, no agent working files, no CI workflows, no
third-party dependencies — and outside pull requests are re-implemented by
the maintainers, not merged as they are.

When one arrives anyway:

- **Read it as a proposal and a report.** A bundle can be refused and still
  carry a real bug report or a sound fix; take those out and judge each on its
  own.
- **Re-implement what is wanted** in the repository's conventions, with tests
  and both READMEs. Do not copy the pull request's code.
- **Credit the contributor** in the commit message (`Refs: #N`) and the
  changelog, and **follow up on the pull request when it ships**. Close it with
  the reasons — a bundle to split, agent files, a rule it hit — and point open
  questions to issues.
- A repository with its own `CONTRIBUTING.md` (a developer guide, say) keeps a
  link to the organization's one; the default is not shown where a repository
  has its own.
- A fork that publishes builds under our app name and bundle identifier, or with
  our README's claims about signing and Homebrew, is pointed to CONTRIBUTING's
  "Forks and redistribution" (ADR-024 §5): `jp.nlink.*` identifiers belong to the
  official builds.

---

## Build Conventions

### Always use `make`, never `go build` directly

All builds must go through the Makefile. **Never run `go build` (or `go install`) directly
in a project directory.**

- `go build` without `-o dist/...` drops the binary in the current directory,
  polluting the working tree and causing spurious `untracked content` in the parent
  submodule.
- The Makefile encodes the correct output path (`dist/`), LDFLAGS (`-X main.version`),
  and `CGO_ENABLED=0` for all targets.

| Task | Command |
|------|---------|
| Build for current platform | `make build` |
| Build all platforms | `make build-all` |
| Run tests | `make test` (or `go test ./...` — safe, no binary output) |
| Verify build + tests | `make check` |

> `go test ./...` is fine to run directly — it does not produce stray binaries.

### Recursive rewrites: prefer module-scoped tools, and install the guard

A command that walks a directory tree and rewrites files in place — `gofmt -w`,
`sed -i`, `prettier --write`, `black`, `ruff format`, `swift format -i -r` —
destroys work far outside the intended repository when the working directory
is not what you assumed.
This has happened twice in this organization: `gofmt -w .` executed from the
workspace root reformatted every Go file in every series (26 repos the first
time, 39 the second). Nothing was lost, because nothing had been committed, but
both incidents produced a workspace full of unreviewed changes.

**Two controls, in this order.**

1. **Choose tools that fail instead of ranging.** Module-scoped commands stop at
   the module boundary, so a wrong working directory becomes a harmless error
   rather than a mass edit:

   | Instead of | Use | Behaviour outside a module |
   |---|---|---|
   | `gofmt -w .` | `go fmt ./...` | fails: "directory prefix . does not contain main module" |
   | `gofmt -w .` (single repo) | `gofmt -w /absolute/path/to/repo` | writes only where told |
   | `ruff format` | `ruff format /absolute/path` | writes only where told |
   | `swift format -i -r .` | `swift format -i -r /absolute/path/to/repo/Sources` | writes only where told |

2. **Install the mechanical guard.** A written rule is not a control: the
   accident happens exactly when attention lapses, which is also when the rule
   is forgotten — the second incident occurred with the rule already written
   down. The guard is a Claude Code `PreToolUse` hook that refuses a recursive
   in-place rewrite whose target is relative or absent:

   ```sh
   .github/scripts/install-claude-guards.sh          # install / update
   .github/scripts/install-claude-guards.sh --check  # verify (check-org.sh runs this)
   ```

   It installs `.github/claude-code/guard-recursive-write.py` into
   `~/.claude/hooks/` and merges the hook into `~/.claude/settings.json`,
   leaving other settings untouched. It is idempotent, and it runs the guard's
   own test battery (`guard-recursive-write-test.py`) before installing, so a
   guard edited into uselessness cannot reach a machine.

   The tools it knows are the tables at the top of the guard
   (`IN_PLACE_WRITERS`, `SUBCOMMAND_WRITERS`) — that file is the list, it is
   not repeated here. Besides its own name, a tool is recognised behind
   `xcrun [options]`, and swift-format also as SwiftPM's two-word form
   `swift format`.

   Allowed through: absolute targets, `~`-rooted targets, a command anchored by
   a leading `cd /absolute/path &&`, and every read-only or module-scoped
   command (`gofmt -l .`, `go fmt ./...`, `grep -r`, `swift format lint -r .`).

   `check-org.sh` audits the installation, so a new machine that skipped setup
   shows up as a failed check rather than as the next incident.

   **Known limit:** the hook inspects shell commands. Code that performs the
   same rewrite from inside a script or program it launches is not covered.
   Narrowing writable paths (`sandbox.filesystem.denyWrite`, or a tighter set
   of `additionalDirectories`) is the stronger control where that matters.

### Deleting files

Deletion on a machine that holds real data — the development Mac included — is
written out in full:

- **Full paths, one file at a time.** Check the target with `ls` first, and
  delete only files this piece of work is known to have created.
- **No wildcards.** A glob cannot tell your files from anyone else's.
- **No recursion.** Do not run `rm -r` / `rm -rf`. When a directory tree has to
  go, report its path and contents and leave the removal to the maintainer.

A build recipe that removes a fixed path it generates itself (`rm -rf dist` in
a Makefile) is outside this rule: the path is reviewed with the recipe and does
not depend on what a command happens to match.

Why (2026-08-20): cleaning up after an E2E run, `rm -f <state dir>/sessions/2026*`
matched every real session transcript in a shared state directory, because
they all begin with the date. Recovery from a local snapshot was luck.

### Build output directory

All build targets must output to `dist/`:

| Target | Output |
|--------|--------|
| `make build` | `dist/<binary>` |
| `make build-all` | `dist/<binary>-<os>-<arch>` |
| `make clean` | `rm -rf dist/` |

**Prohibited patterns:**

- Output to project root (`go build -o <binary> .`) — pollutes the working tree
  and causes `.gitignore` confusion.
- Output to `bin/` — non-standard for this organization. Use `dist/` exclusively.
- Using separate variables for `build` and `build-all` output dirs within one
  Makefile (e.g. `BIN_DIR` for one target and `DIST_DIR` for the other).

The rule is about the **path**, not the variable name: `BIN_DIR := dist` is
conventional, because the resolved output is still `dist/`. `check-org.sh`
resolves the variable's value and compares that, so any name is accepted as
long as one variable is used consistently and its value is `dist`.

### `.gitignore` rules for build artifacts

1. **Always include `dist/`** in `.gitignore`.
2. **Never include bare binary names** (e.g. `my-tool`) — without a leading `/`,
   git treats it as a pattern matching any path, which silently excludes
   `cmd/my-tool/` or other source directories with the same name.
3. **Do not include `/my-tool` or `bin/`** — if `make build` outputs to `dist/`,
   these patterns are unnecessary and become stale traps.

**Rule of thumb:** If `dist/` is in `.gitignore`, no other build artifact
patterns should be needed.

### `main.go` placement

`main.go` must be at the **project root**, not inside `cmd/<name>/`.

```
my-tool/
  main.go          ← entry point (package main)
  cmd/             ← cobra commands (package cmd)
    root.go
    ...
  internal/        ← private packages
```

Placing `main.go` inside `cmd/<name>/` creates a risk: if `.gitignore` excludes
the binary name without a leading `/`, the entire `cmd/<name>/` directory becomes
invisible to git — a **silent code-loss** scenario.

### Multi-binary Go projects

Some projects legitimately need multiple entry points (e.g. a main CLI and an
evaluation tool). In this case, use `cmd/` subdirectories:

```
my-tool/
  main.go              ← primary entry point (always at root)
  cmd/
    root.go
    eval/
      main.go          ← secondary entry point
```

**Rules for multi-binary projects:**

- The **primary** entry point must still be `main.go` at the project root.
- Secondary entry points may live under `cmd/<subcommand>/main.go`.
- `Makefile` must have explicit build targets for each binary, all outputting
  to `dist/`.
- Document the multi-binary structure in `AGENTS.md`.

### AGENTS.md accuracy

Each project's `AGENTS.md` must describe **that specific project**.
When creating a new project by copying from an existing one, always update:

- The title and description
- Build output paths
- Key structure listing
- Module path
- Environment variable names

Stale or copied-from-another-project `AGENTS.md` files mislead both human
developers and AI agents.

---

## Release Archive Standard

Every repo that ships a built release archive (Go CLI, native GUI) uses one
uniform archive convention across all platforms. Signing / notarization (next
section) rides on top of this.

**Applies to:** repos distributing built macOS / Linux / Windows archives. Not
Python (uv), pure bash, embedded (M5Stack), or libraries — those use their
native channels. Lab repos are exempt until they graduate to a notarized release.

### Naming (all platforms)

Every release asset is named:

    <name>-v<version>-<os>-<arch>.<ext>

| Token | Value |
|---|---|
| `<name>` | canonical name — the command name for a CLI (`mdv`), the repo name in kebab-case for a GUI (`image-forge-gui`) |
| `<version>` | git tag with a single leading `v` (`v0.3.2`). If a build reads the version without the `v` (e.g. Tauri's `package.json`), the Makefile adds it. |
| `<os>` / `<arch>` | `darwin` / `linux` / `windows` × `arm64` / `amd64` — arch is **always** explicit |
| `<ext>` | `.zip` for darwin & windows; `.tar.gz` permitted for linux. **darwin never uses tar.gz or dmg.** |

### Archive contents

- **CLI archive:** the canonical binary named `<name>` (no os/arch/version suffix
  inside the archive) + `README.md` + `LICENSE`. Extra license notices
  (`FONTS_LICENSE`, etc.) are allowed when warranted.
- **GUI archive:** the notarized + stapled `<Name>.app`, archived with
  `ditto --norsrc --noextattr -c -k --keepParent` (see §Code Signing → GUI app
  signing: without the two flags the zip carries `._` entries that break the
  seal when unpacked with `unzip`). Nothing else is
  bundled — extra files would disturb the signed bundle; README/LICENSE live in
  the repo and on the release page. The `.app`'s internal display name is not
  normalized; only the archive name is.
- **One archive per (os, arch).** No parallel `.dmg` beside the zip.
- **No macOS file metadata in a Linux archive.** macOS `tar` writes each file's
  extended attributes (`com.apple.provenance`; a Dropbox attribute in a synced
  tree) into a `.tar.gz` twice: as `._` AppleDouble members, which GNU tar
  extracts as stray files, and as `LIBARCHIVE.xattr.*` / `SCHILY.xattr.*` pax
  headers, which it reports as unknown keywords. Archive with
  `COPYFILE_DISABLE=1 tar --no-xattrs` — each setting stops one of the two —
  and let `verify-release` judge the result (see §Code Signing → Verifying a
  release). A plain `tar -t` on macOS folds `._` members away; list with
  `tar --options 'tar:!mac-ext' -tzf` to see them. Read the pax headers
  themselves (Python's `tarfile`), not the decompressed stream: a grep of the
  stream also matches a bundled file that mentions the keywords, and
  slack-router's CHANGELOG.md stopped its release that way.

### darwin architecture policy (effective 2026-07-12)

- **darwin ships arm64 only.** darwin-amd64 (Intel) is discontinued and
  **universal binaries are not produced** (wasted size).
- Remove darwin-amd64 and universal (`lipo`) from each Makefile's `build-all` /
  `package` / notarize steps. For GUI `.app`s, confirm the bundle is arm64-only
  (`lipo -archs` / `file`), not universal.
- **darwin only.** Linux / Windows keep their existing multi-arch matrix
  (linux-amd64, linux-arm64, windows-amd64, …).

Migration is progressive: bring each repo's Makefile into line, verify signing
and notarization still pass, then cut a fresh release (a packaging / build-config
version bump) so the published archive adopts the standard. Old tags are not
re-cut.

---

## Code Signing and Notarization (macOS)

### Principle

Public macOS release zips must be **Developer ID signed and Apple-notarized**.

End users should be able to download → unzip → run a release binary without
any of the Gatekeeper bypass rituals (right-click → Open, `xattr -d
com.apple.quarantine`, manual re-codesign). Local users (incl. the
maintainer) running these binaries from Dropbox-synced or other
FileProvider-managed paths must not be SIGKILL'd by macOS's
ad-hoc-signed + `com.apple.provenance` distrust policy.

This applies to every public Go CLI project. Wails / Swift / Tauri
`.app` bundles follow a related but distinct pipeline (see §Wails / GUI
apps below).

### Architecture

Two scripts, both committed to each project's `scripts/` directory:

| Script | Role | Skips when |
|---|---|---|
| `scripts/codesign-darwin.sh <binary> [identity]` | Signs darwin Mach-O with Hardened Runtime + Apple timestamp | Non-Darwin host, file not Mach-O, no matching identity in keychain |
| `scripts/notarize-darwin.sh <zip> [profile]` | Submits zip to Apple notary, waits for verdict | Non-Darwin host, no keychain profile present |

Both scripts skip gracefully when credentials are unavailable, so
contributors without an Apple Developer Program account, and CI
environments without injected credentials, can still build — they just
get ad-hoc-signed un-notarized output with a one-line warning instead
of a hard failure.

Canonical source: `templates/codesign-darwin.sh` and
`templates/notarize-darwin.sh` in `nlink-jp/.github`. Each project
copies these into its own `scripts/` directory verbatim. Updates to the
templates propagate by re-copy (no submodule).

### One-time machine setup

Required only on machines that actually sign + notarize releases:

1. **Apple Developer Program** membership ($99/year, individual or
   organization). The team must include the developer (or be the
   developer themselves for individual programs).

2. **Developer ID Application** certificate in the local keychain:

   ```
   Xcode → Settings → Accounts → Apple ID → Manage Certificates → +
       → Developer ID Application
   ```

   Verify:

   ```sh
   security find-identity -v -p codesigning
   # 1) <hash> "Developer ID Application: <name> (<TEAM_ID>)"
   ```

3. **App Store Connect API key (Team Key)** stored in the keychain
   under a generic profile name (`nlink-jp-notary` by convention):

   - https://appstoreconnect.apple.com/access/integrations/api →
     **Team Keys** tab → **+** → Access: **Developer** (minimum)
   - Download `.p8` to `~/Library/Keys/AuthKey_<KEY_ID>.p8`
     (one-time download; if lost, revoke and create a new key)
   - Copy the **Key ID** and the **Issuer ID** (shown at the top of
     the Team Keys page; Individual Keys do not expose an Issuer ID
     and cannot be used with notarytool's `--issuer` flow)
   - Store credentials in keychain:

     ```sh
     xcrun notarytool store-credentials nlink-jp-notary \
         --key   ~/Library/Keys/AuthKey_<KEY_ID>.p8 \
         --key-id <KEY_ID>
     # prompts interactively for Issuer ID — keeps it out of shell history
     ```

   - Verify:

     ```sh
     xcrun notarytool history --keychain-profile nlink-jp-notary
     # No submission history.  (success — credentials authenticated)
     ```

### Per-project Makefile integration

In each Go CLI project's `Makefile`:

```makefile
# Defaults: match a generic Developer ID Application cert and a generic
# keychain profile name. No personal identifier, team ID, or credential
# lands in the committed Makefile.
CODESIGN_IDENTITY ?= Developer ID Application
NOTARY_PROFILE    ?= nlink-jp-notary

# darwin ships arm64 only (no amd64, no universal). linux/windows keep their matrix.
PLATFORMS := darwin/arm64 linux/amd64 linux/arm64 windows/amd64

build:
	@mkdir -p dist
	go build -trimpath $(GOFLAGS) -o dist/$(BINARY) .
	@scripts/codesign-darwin.sh dist/$(BINARY) "$(CODESIGN_IDENTITY)"

build-all:
	@mkdir -p dist
	@for p in $(PLATFORMS); do os=$${p%/*}; arch=$${p#*/}; \
		ext=""; [ "$$os" = windows ] && ext=".exe"; \
		GOOS=$$os GOARCH=$$arch go build -trimpath $(GOFLAGS) -o dist/$(BINARY)-$$os-$$arch$$ext . ; \
	done
	@scripts/codesign-darwin.sh dist/$(BINARY)-darwin-arm64 "$(CODESIGN_IDENTITY)" "$(BINARY)"

## vuln: known vulnerabilities in the modules and the standard library each
## release build uses (govulncheck) — once per platform in PLATFORMS, with the
## environment build-all builds it with, because an advisory in an OS-only
## package shows only in that OS's build. `package` depends on it, so a release
## cannot be built past a finding. It needs the network, and its database
## changes under an unchanged tree: a finding can appear without a commit.
vuln:
	@for p in $(PLATFORMS); do os=$${p%/*}; arch=$${p#*/}; \
		echo "govulncheck $$os/$$arch"; \
		GOOS=$$os GOARCH=$$arch govulncheck ./... || exit 1; \
	done

# Archive: <name>-v<version>-<os>-<arch>.<ext>  (darwin/windows = zip, linux = tar.gz)
# The in-archive binary is the canonical <name>; README.md + LICENSE are bundled.
# linux tar needs both settings: COPYFILE_DISABLE=1 stops ._ AppleDouble members,
# --no-xattrs stops extended attributes written as pax headers. Without the
# owner options tar records the account that runs it in every member.
package: vuln build-all
	@cd dist && for p in $(PLATFORMS); do os=$${p%/*}; arch=$${p#*/}; \
		ext=""; [ "$$os" = windows ] && ext=".exe"; \
		stage=_pkg; rm -rf $$stage; mkdir -p $$stage; \
		cp "$(BINARY)-$$os-$$arch$$ext" "$$stage/$(BINARY)$$ext"; \
		cp ../README.md ../LICENSE $$stage/; \
		base="$(BINARY)-$(VERSION)-$$os-$$arch"; \
		if [ "$$os" = linux ]; then ( cd $$stage && COPYFILE_DISABLE=1 tar --no-xattrs --uid 0 --gid 0 --uname root --gname root -czf "../$$base.tar.gz" * ); \
		else ( cd $$stage && zip -q "../$$base.zip" * ); fi; \
		rm -rf $$stage; \
	done
	@scripts/notarize-darwin.sh dist/$(BINARY)-$(VERSION)-darwin-arm64.zip "$(NOTARY_PROFILE)"

## verify-release: refuse to release a zip that is un-notarized, stale, does
## not unpack, does not run, or holds a build from another tag, and a linux
## archive that carries macOS metadata or anything but its canonical files.
## Every step fails closed; only the spctl line is informational.
verify-release:
	@test -f "dist/$(BINARY)-$(VERSION)-darwin-arm64.zip.notarized" || { \
		echo "verify-release: FAIL — $(BINARY)-$(VERSION)-darwin-arm64.zip has no notarization marker."; \
		echo "  make package must end with '[notarize] ...: Accepted'. Do not upload this zip."; \
		exit 1; }
	@test "dist/$(BINARY)-$(VERSION)-darwin-arm64.zip.notarized" -nt "dist/$(BINARY)-$(VERSION)-darwin-arm64.zip" || { \
		echo "verify-release: FAIL — the zip was rebuilt after its marker (re-run make package)."; \
		exit 1; }
	@tmp=$$(mktemp -d); rc=0; \
		if ! unzip -oq "dist/$(BINARY)-$(VERSION)-darwin-arm64.zip" -d "$$tmp"; then \
			echo "verify-release: FAIL — the zip does not unpack. Do not upload it."; rc=1; \
		elif ! out=$$("$$tmp/$(BINARY)" --version 2>&1); then \
			echo "verify-release: FAIL — the packaged binary does not run:"; \
			echo "  $$out"; rc=1; \
		elif ! printf '%s\n' "$$out" | grep -qF "$(VERSION)"; then \
			echo "verify-release: FAIL — the packaged binary reports \"$$out\", not $(VERSION)."; \
			echo "  The zip holds a build from another tag (re-run make package)."; rc=1; \
		else \
			echo "  $$out"; \
			spctl -a -vv -t install "$$tmp/$(BINARY)" 2>&1 | head -2 || true; \
		fi; \
		rm -rf "$$tmp"; \
		exit $$rc
	@for p in $(PLATFORMS); do os=$${p%/*}; arch=$${p#*/}; \
		[ "$$os" = linux ] || continue; \
		f="dist/$(BINARY)-$(VERSION)-$$os-$$arch.tar.gz"; \
		names=$$(tar --options 'tar:!mac-ext' -tzf "$$f") || { echo "verify-release: FAIL — $$f does not list."; exit 1; }; \
		if printf '%s\n' "$$names" | grep -qE '(^|/)(\._|PaxHeader|__MACOSX)'; then \
			echo "verify-release: FAIL — $$f carries macOS metadata entries."; \
			echo "  macOS tar writes ._ members unless COPYFILE_DISABLE=1 is set, and lists them only with !mac-ext."; \
			exit 1; fi; \
		xh=$$(python3 -c 'import sys, tarfile; print(" ".join(m.name for m in tarfile.open(sys.argv[1]) if any(k.startswith(("LIBARCHIVE.xattr.", "SCHILY.xattr.")) for k in m.pax_headers)))' "$$f") || { \
			echo "verify-release: FAIL — $$f cannot be read for its pax headers (python3 tarfile)."; exit 1; }; \
		if [ -n "$$xh" ]; then \
			echo "verify-release: FAIL — $$f carries extended attributes as pax headers ($$xh)."; \
			echo "  macOS tar writes them unless called with --no-xattrs; COPYFILE_DISABLE alone does not."; \
			exit 1; fi; \
		got=$$(printf '%s\n' "$$names" | LC_ALL=C sort | tr '\n' ' '); \
		want=$$(printf '%s\n' "$(BINARY)" README.md LICENSE | LC_ALL=C sort | tr '\n' ' '); \
		if [ "$$got" != "$$want" ]; then \
			echo "verify-release: FAIL — $$f holds $$got; expected $$want"; exit 1; fi; \
	done
	@scripts/verify-build-paths.py dist "$(VERSION)"
	@echo "verify-release: OK ($(VERSION), notarized, unpacks, runs, reports its version, clean linux archives, no build paths)"
```

**`package` depends on `vuln`.** A Go release is built past `govulncheck`: the
target that makes the release depends on one whose recipe runs it, so a known
vulnerability stops the build instead of being a step someone has to remember.
A sweep on 2026-11-14 found released binaries carrying reachable advisories the
source had already fixed, and others built with a toolchain several patch
releases behind; every Go repository with a release target carries the gate
since that day, and `check-org.sh` (check 20) keeps a new one from leaving it
out. Three things about it:

- **Scan the build the release makes.** `./...` is right for most tools. A cgo
  tool released under a build tag scans with that tag and its own package list
  (`govulncheck -tags "$(TAGS)" $(PKGS)`); without them the cgo bridge is not
  scanned, and a vendored tree with stray Go files stops the load.
- **Scan every platform the release builds, as the build builds it.**
  `govulncheck` judges one OS and architecture per run: an advisory in an
  OS-only package (`golang.org/x/sys/windows`, say) is a module-level line on
  macOS and never stops a gate that scans the host's build alone. So `vuln`
  loops over `PLATFORMS` exactly as `build-all` does, with the same environment
  words before the command — `CGO_ENABLED=0` where the build sets it, nothing
  where it does not. A Makefile that builds each platform on its own line
  scans each on its own line. All 62 Makefiles that ship a Linux or Windows
  build from the host were converted on 2026-11-14, after every one of their
  247 builds was scanned and found clean.
- **A cgo build for another OS is scanned where it is built.** gem-query,
  json-to-sqlite and lite-rag build their Linux (and Windows) binaries with cgo
  inside a container; `govulncheck` on macOS cannot load that build, and with
  `CGO_ENABLED=0` it loads a different one or none. So the container recipe
  runs a scan target right before the build target (`make vuln-linux-native
  build-linux-native`), with the build's own environment — `GOOS`, `GOARCH`,
  `CGO_ENABLED=1`, the cross `CC` — and a finding ends the run there. The
  container installs `govulncheck` by version (`GOVULNCHECK_VERSION`), as a
  file target outside `GOPATH/bin`: where the repository directory is the
  GOPATH, that directory already holds the host's macOS binary. `make vuln` on
  the host judges the darwin build.
- **Its database moves under an unchanged tree.** A release that built
  yesterday can stop today. That is the gate working: update the module (or the
  `go` line, when the standard library carries the fix) and release that.

A repository that releases through another target wires the same dependency
there: the target whose recipe notarizes is the release target, whatever it is
called. A library has no release target and no gate; its consumers' gates see
what they link.

Two scripts in `.github/scripts/` exist for this recipe.
`close-verify-release-gate.py --check|--apply <Makefile>...` converts the open
form deterministically: it takes the zip path and the in-zip binary path from
the matched block and refuses to touch a Makefile whose block does not match
exactly once, so a gate is never rewritten on a guess.
`exercise-release-gate.sh <repo>` drives one repo's gate through fourteen states
with a stand-in shell script as the packaged binary, so it needs no build: no
marker, **correct**, a build from another tag, a zip that does not unpack, a
binary that does not run, and a marker older than its zip; then, for the last
Linux archive, `._` members, xattr pax headers, both, an extra entry, a missing
entry, no archive, and — **must pass** — clean headers with the xattr keywords
in the files' text; and last a binary that names this machine's home directory. The zip, the archive names and their contents are all
read from the gate's own refusals, and every Linux fixture is read back with
Python's `tarfile` (which does not fold `._` members) before the gate sees it.
It refuses to run over a non-empty `dist/` and removes only what it created.
The open form accepts three of the first six; a Linux check that lists with a
plain `tar -tzf` accepts the `._` row, and one that greps the decompressed
stream for the xattr keywords refuses the last. Keep the correct rows: a table of
failures alone shows only that the gate refuses something, not that it still
accepts what it should — an earlier run of this exercise had every row failing at the freshness
gate because the zip and its marker were created in the same second, and it
looked like a working comparison.

The marker is written by `notarize-darwin.sh` only on `status: Accepted`
(and cleared at script start). The `-nt` freshness test is the CLI's
second gate: bare zips cannot be stapled, so unlike GUI bundles there is
no offline `stapler validate` — a zip rebuilt after its marker must be
re-notarized. The third block then opens the zip the way a user would:
it must unpack, the packaged binary must answer `--version`, and the
answer must contain `$(VERSION)` — a zip left over from another tag
passes the first two gates and fails here. Each failure sets `rc=1` and
the block ends with `exit $$rc`; the temporary directory is removed on
every path. The spctl line is informational only, and it is the **only**
statement allowed to carry `|| true` (piped through `head` it reports
nothing usable as an exit code, and the online ticket lookup can lag a
fresh submission).

Do not write this block as one `a && b && c | head || true` chain. `||`
binds the whole `&&` list to its left, so the `|| true` meant for the
last command absorbs every failure before it, and the target prints
`OK` for a zip that does not unpack. The template shipped in that form
until 2026-09; a repository whose recipe still reads
`head -2 || true; \` followed directly by `rm -rf "$$tmp"` carries the
open gate. A gate run by hand once per release only ever sees good
input, so exercise it in both directions when you touch it: one passing
state and the five failing ones (no marker, marker older than the zip,
a zip that does not unpack, a binary that does not run, a build from
another tag).

Copy the three scripts verbatim from `nlink-jp/.github/templates/`:

```sh
cp ~/works/nlink-jp/.github/templates/codesign-darwin.sh scripts/
cp ~/works/nlink-jp/.github/templates/notarize-darwin.sh scripts/
cp ~/works/nlink-jp/.github/templates/verify-build-paths.py scripts/
chmod +x scripts/codesign-darwin.sh scripts/notarize-darwin.sh scripts/verify-build-paths.py
```

### What does NOT go in the repo

- The signing identity name (`Developer ID Application: <name>
  (<TEAM_ID>)`) — Makefile uses the generic `Developer ID
  Application` prefix; the keychain auto-matches by certificate
  type. The maintainer's real name (PII) stays out of source.
- The Team ID — it appears in signed binaries by design, but
  committing it serves no purpose.
- The App Store Connect API key (`.p8`), Key ID, or Issuer ID —
  these stay in the local keychain (via `store-credentials`) and
  in `~/Library/Keys/` (outside any repo).

The committed Makefile and scripts contain only generic identifiers
(`Developer ID Application`, `nlink-jp-notary`) that other developers
or future team members can override locally.

### Verifying a release

After `make package`, before uploading:

```sh
# Signature present + Developer ID issuer
codesign -dv dist/<binary>-darwin-arm64

# Notarization ticket attached (Apple-side online check)
spctl --assess --type install \
      --context context:primary-signature \
      dist/<binary>-darwin-arm64
```

For GUI `.app` bundles (Wails / Tauri / Swift), the verification
sequence is slightly different — bundles support stapling, so you
should confirm the ticket is embedded:

```sh
# Signature + Hardened Runtime + Developer ID issuer
codesign -dvv dist/<App>.app

# Embedded notarization ticket
xcrun stapler validate dist/<App>.app

# The only gate that matters: Gatekeeper accepts as notarized
spctl --assess --type execute --verbose=4 dist/<App>.app
# Expected: "<App>.app: accepted   source=Notarized Developer ID"
```

For the notarytool submission log on a specific submission:

```sh
xcrun notarytool log <submission-id> --keychain-profile nlink-jp-notary
```

GUI repos additionally carry a mechanical gate: `make verify-release`.
`notarize-darwin-app.sh` writes a `<app>.notarized` marker **only** after
`status: Accepted` (and clears any previous marker at startup), and
`verify-release` requires the marker plus an offline `stapler validate`
of the bundle. The notarize step itself stays fail-open by design
(contributors without credentials can still build), which is exactly why
manual log-reading is not enough: an unattended release once shipped the
fail-open path with everything green (the screen locked mid-run and the
keychain probe failed). Run `make verify-release` after `make package`,
before any `gh release upload`.

A GUI's `verify-release` also calls `scripts/verify-app-zip.sh` on the
release zip — the vendored copy of `templates/verify-app-zip.sh`. It judges the
zip users download, on two things that passed every other gate while wrong:

- **No macOS metadata:** no entry named `._*` at any depth and nothing under
  `__MACOSX/`. A plain `ditto -c -k` stores extended attributes as `._` entries;
  unpacked with `unzip` they become files inside the bundle, and codesign and
  Gatekeeper then refuse it ("a sealed resource is missing or invalid"). Finder,
  `ditto -x -k` and Homebrew merge them back, so nothing noticed — 18 of 19 GUI
  releases carried them (measured 2026-09-27).
- **An app icon:** exactly one top-level `.app` whose `Info.plist` names a
  `CFBundleIconFile`, and that file in `Contents/Resources/` (whole entry name)
  as an icns. Signing and notarization pass without an icon, and a menu-bar app
  never shows in the Dock: m5-system-panel v0.1.0 shipped iconless.

`.github/scripts/exercise-app-zip-gate.sh [zip...]` drives the script through
its passing and refusing states and over real zips (`fail:<zip>` expects a
refusal).

### Build paths in release archives

**A release archive names no path of the machine that built it.** Compilers
write the absolute path of every source file into the binary, which publishes
the builder's account name and directory layout. The current releases of 90 of
99 tools carried them when they were first looked for (2026-12-24): check 11
reads tracked files, and nothing read the archives.

| Built with | What removes the paths | Measured |
|---|---|---|
| Go, cgo included | `go build -trimpath` (`wails build -trimpath`) | scat, active-lens and nagent: none left |
| Swift | `strip -S` on the executable, after it is copied into the bundle and **before** it is signed | the 19 released apps: none left |
| C / C++ linked into a Go binary | `-ffile-prefix-map=$(HOME)=~` in `CMAKE_C_FLAGS`, `CMAKE_CXX_FLAGS`, `CMAKE_OBJC_FLAGS` and `CMAKE_OBJCXX_FLAGS` — the Metal backends are Objective-C, which the first two do not reach; `-trimpath` does not reach a library cmake built | image-forge and voice-scribe, whole binary: none left |
| arduino-cli firmware | the same flag in `compiler.c.extra_flags` and `compiler.cpp.extra_flags` | m5-system-panel's firmware: 3 to none |
| Linux `tar.gz` | `tar --uid 0 --gid 0 --uname root --gname root`: tar records the account that runs it as every member's owner | the 64 repositories that write one, 2026-12-31 |
| Rust (Tauri) | `RUSTFLAGS=--remap-path-prefix=$(HOME)=~` | not measured — no active repository builds with it |

- **An existing cmake build tree keeps its old flags.** Adding the flag to the
  Makefile changes nothing in a tree that is already configured, so the Makefile
  looks for the flag in `CMakeCache.txt` and configures again without it
  (image-forge and voice-scribe do).
- **A GUI that bundles a CLI ships the CLI's paths too.** Release the CLI first.
- **`strip -S` takes the line numbers out of crash reports.** Where they are
  needed, run `dsymutil` on the executable before stripping it and keep the
  `.dSYM` on the build machine; it holds the paths, so it is never published.

`make verify-release` calls `scripts/verify-build-paths.py <dist> <version>` —
the vendored copy of `templates/verify-build-paths.py` — which reads every file
in every zip and `tar.gz` of that version and refuses one that names this
account's home, and any `tar.gz` member not owned by root. It reads the archives rather than the flags, so it holds
whatever the language and whichever dependency brought the path. A prebuilt
library's own builder (`/Users/runner/…`) is not refused.

`check-org.sh` (check 22) fails any repository whose `verify-release` does not
make the call. Every repository was converted in one pass (2026-12-31), not left
for its next release to remember; nothing was re-released for it, so an archive
published before then may still hold paths until the tool's next version.

### Why no stapling for CLI binaries

`stapler staple` only works on app bundles, `.dmg`, and `.pkg`.
Bare CLI binaries inside a zip cannot be stapled. Instead, the
notarization ticket lives on Apple's servers and macOS checks it
**online** the first time the binary is launched on a given
machine. This is the standard Apple-supported pattern for CLI
distributables. Offline first-launch on a fresh machine shows a
brief verification dialog; once cached, subsequent launches are
instant.

### GUI app (`.app`) signing

`.app` bundle projects use a distinct pipeline from CLI binaries
because:

- The signature must cover the whole bundle (`--deep`), not just
  the inner Mach-O executable.
- Hardened Runtime breaks WebKit JIT, so embedded-WebView frameworks
  (Wails / Tauri) need explicit JIT entitlements or the frontend
  silently renders blank. Native Swift / AppKit apps do **not**.
- `.app` bundles **can** be stapled, so the notarization ticket
  travels with the build and offline first-launch works without
  any dialog (unlike CLI binaries — see previous section).

**Reference templates** in `templates/`:

| File | Purpose |
|---|---|
| `codesign-darwin-app.sh` | Deep-sign an `.app` with Hardened Runtime + timestamp + optional entitlements. Skips gracefully without an identity. |
| `notarize-darwin-app.sh` | Submit `.app` (wrapped in temp zip), wait, then `stapler staple` the bundle. |
| `entitlements-wails.plist` | Minimal WebKit-JIT entitlements: `allow-jit` + `allow-unsigned-executable-memory`. Used by both Wails and Tauri. |
| `verify-app-zip.sh` | Refuse an `.app` release zip that carries macOS metadata (`._*`, `__MACOSX/`) or whose app has no icon (`CFBundleIconFile` → `Contents/Resources/<file>`, an icns). Called from `verify-release`; byte-identical copies (check-org 10, 18). |

**Universal rules across all frameworks**:

- **`ditto`, not `cp -r`**, for any bundle move or copy: a `cp -r`
  copy has aborted at launch with "SIGKILL (Code Signature Invalid)".
  The seal of an `.app` is files (`_CodeSignature/`, the stapled
  ticket, the signature inside each Mach-O), not extended attributes:
  zipped with `ditto --norsrc --noextattr -c -k --keepParent <app>.app
  <out>.zip`, all 19 GUI apps kept `codesign --verify --deep --strict`,
  `stapler validate` and `source=Notarized Developer ID` through a plain
  `unzip` (measured 2026-09-27). Without those two flags, ditto writes
  each file's extended attributes into the zip as `._` entries, and a
  plain `unzip` puts them inside the bundle and breaks the seal.
- **Sign first, staple second**: notarize before stapling, and
  staple the **same** `.app` file you ship. Stapling rewrites
  `_CodeSignature/` resources — never re-zip from a different
  `.app` after stapling.
- **Distribution format**: every GUI framework ships a zipped `.app`
  (`ditto --norsrc --noextattr -c -k --keepParent`), named `<name>-v<version>-darwin-arm64.zip`
  per §Release Archive Standard. **No `.dmg`** — Tauri is configured with
  `--bundles app` so it never emits one. (`.app` and `.dmg` both support
  `stapler staple`; CLI Mach-O binaries do not.)
- **App-specific entitlements**: if a project needs more than the
  base entitlements (Apple Events, microphone, location, etc.),
  **copy** the template into the project as
  `scripts/entitlements.plist` and add the extra keys there.
  Do **not** edit the template in `templates/` — every additional
  entitlement weakens Hardened Runtime guarantees and should be a
  per-app decision.

The next three subsections cover what's different per framework.

#### Wails (Go + WebKit)

Used by: no active app — the last two, `shell-agent-v2` and `csv-editor`,
are archived. Pattern: `wails build`
emits an ad-hoc-signed `.app` under `build/bin/`, then a post-build
script applies Developer ID signing.

Per-project layout:

- `scripts/codesign-darwin-app.sh` — copied verbatim from
  `templates/`
- `scripts/notarize-darwin-app.sh` — copied verbatim from
  `templates/`
- `scripts/entitlements.plist` — copied from
  `templates/entitlements-wails.plist`
- `app/Makefile` — wires the scripts into `build` + `package`
  targets (Wails projects keep main.go under `app/`)

`app/Makefile`:

```makefile
APP     := <app-name>
VERSION ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo "dev")
LDFLAGS := -X 'main.version=$(VERSION)'

CODESIGN_IDENTITY ?= Developer ID Application
NOTARY_PROFILE    ?= nlink-jp-notary
ENTITLEMENTS      ?= ../scripts/entitlements.plist

CODESIGN_SCRIPT := ../scripts/codesign-darwin-app.sh
NOTARIZE_SCRIPT := ../scripts/notarize-darwin-app.sh

build:
        wails build -trimpath -ldflags "$(LDFLAGS)"
        @$(CODESIGN_SCRIPT) build/bin/$(APP).app "$(CODESIGN_IDENTITY)" "$(ENTITLEMENTS)"
        mkdir -p dist
        rm -rf dist/$(APP).app
        ditto build/bin/$(APP).app dist/$(APP).app

# The Go half of the app is a Go release like any other: see `vuln` in
# §Per-project Makefile integration.
vuln:
        govulncheck ./...

package: vuln build
        @$(NOTARIZE_SCRIPT) dist/$(APP).app "$(NOTARY_PROFILE)"
        cd dist && /usr/bin/ditto --norsrc --noextattr -c -k --keepParent \
                $(APP).app $(APP)-$(VERSION)-darwin-arm64.zip

verify-release:
        @test -f "dist/$(APP).app.notarized" || { \
                echo "verify-release: FAIL — dist/$(APP).app has no notarization marker."; \
                echo "  make package must end with '[notarize-app] ...: Accepted and stapled'. Do not upload."; \
                exit 1; }
        @xcrun stapler validate dist/$(APP).app
        @test -f "dist/$(APP)-$(VERSION)-darwin-arm64.zip" || { \
                echo "verify-release: FAIL — release zip missing"; exit 1; }
        @../scripts/verify-app-zip.sh "dist/$(APP)-$(VERSION)-darwin-arm64.zip"
        @../scripts/verify-build-paths.py dist "$(VERSION)"
        @echo "verify-release: OK ($(VERSION) — marker present, ticket stapled)"
```

Notes:

- The codesign script's 3rd arg points at the entitlements plist;
  Wails apps **must** pass it or WebKit JIT is killed by Hardened
  Runtime and the frontend silently renders blank.
- Some Wails projects also build CGO-linked sub-binaries
  (`go-duckdb`, etc.) — Wails's bundler picks those up and `--deep`
  signing covers them automatically.

#### Tauri (Rust + WebKit)

Used by: `mail-analyzer-gui`. Pattern: `tauri build -- --bundles app`
does the codesign + bundle step **inline** when `APPLE_SIGNING_IDENTITY`
is set in the environment (restricting to the `app` bundle so no `.dmg`
is produced); the post-build script then notarizes + staples the `.app`
and `ditto`-zips it. **nlink-jp ships a zipped `.app`, not a `.dmg`**
(see §Release Archive Standard).

Per-project layout:

- `scripts/entitlements.plist` — copied from
  `templates/entitlements-wails.plist` (Tauri uses WKWebView too;
  same JIT entitlements apply)
- `src-tauri/tauri.conf.json` — adds
  `bundle.macOS.entitlements: "../scripts/entitlements.plist"`
  (path is relative to `src-tauri/`). Do **not** also set
  `bundle.macOS.signingIdentity` — leave it unset so the
  environment variable (below) is the single source of truth.
- `Makefile` (at the project root, not under `src-tauri/`) — wraps
  `npm run tauri build` with the env var and the notarize+staple step.

`Makefile`:

```makefile
APP       := <app-name>
VERSION   := $(shell node -p "require('./package.json').version")
CODESIGN_IDENTITY ?= Developer ID Application
NOTARY_PROFILE    ?= nlink-jp-notary
NOTARIZE_SCRIPT   := scripts/notarize-darwin-app.sh

# We ship a zipped .app, not a DMG — no Rust-triplet arch juggling needed.
APP_PATH := src-tauri/target/release/bundle/macos/$(APP).app

build:
        @if security find-identity -v -p codesigning 2>/dev/null \
                | grep -q "$(CODESIGN_IDENTITY)"; then \
                APPLE_SIGNING_IDENTITY="$(CODESIGN_IDENTITY)" npm run tauri build -- --bundles app; \
        else \
                echo "[codesign] No '$(CODESIGN_IDENTITY)' identity; bundle keeps ad-hoc signature"; \
                npm run tauri build -- --bundles app; \
        fi

# Ship a zipped .app (no DMG): notarize + staple the .app, then ditto-zip it
# as <name>-v<version>-darwin-arm64.zip (the standard archive name).
package: build
        @$(NOTARIZE_SCRIPT) $(APP_PATH) "$(NOTARY_PROFILE)"
        @mkdir -p dist
        @cd $(dir $(APP_PATH)) && /usr/bin/ditto --norsrc --noextattr -c -k --keepParent \
                $(APP).app "$(CURDIR)/dist/$(APP)-v$(VERSION)-darwin-arm64.zip"

verify-release:
        @test -f "$(APP_PATH).notarized" || { \
                echo "verify-release: FAIL — $(APP_PATH) has no notarization marker."; \
                echo "  make package must end with '[notarize-app] ...: Accepted and stapled'. Do not upload."; \
                exit 1; }
        @xcrun stapler validate $(APP_PATH)
        @test -f "dist/$(APP)-v$(VERSION)-darwin-arm64.zip" || { \
                echo "verify-release: FAIL — release zip missing"; exit 1; }
        @scripts/verify-app-zip.sh "dist/$(APP)-v$(VERSION)-darwin-arm64.zip"
        @scripts/verify-build-paths.py dist "v$(VERSION)"
        @echo "verify-release: OK (v$(VERSION) — marker present, ticket stapled)"
```

Tauri-specific traps to be aware of:

- **Ship the `.app`, not the `.dmg`.** `--bundles app` skips DMG
  generation entirely, so the Rust-triplet `aarch64` filename quirk and
  the `sed` arch conversion are gone — we name our own zip
  `<name>-v<version>-darwin-arm64.zip`.
- **Tauri's built-in notarize is incompatible** with our
  `nlink-jp-notary` keychain profile — it expects
  `APPLE_ID + APPLE_PASSWORD + APPLE_TEAM_ID` or an API-key triple
  in the environment. Leave those env vars unset so Tauri prints
  "Warn skipping app notarization" and we handle it ourselves with
  the same `xcrun notarytool` profile every other project uses.
- **Re-running `make package` re-runs `tauri build`**, which
  regenerates the `.app` and strips any staple. That is fine here —
  `package` always re-notarizes + re-staples the freshly built `.app`
  before zipping, so every run yields a correct archive.
- **Confirm the bundle is arm64-only** (`lipo -archs` on the inner
  Mach-O): universal slices waste space and are discontinued.

#### Native Swift / AppKit (Swift Package Manager)

Used by: `instant-translate`. Pattern: `swift build -c release`
produces a bare Mach-O binary; the Makefile manually assembles the
`.app` bundle (`Contents/MacOS/`, `Contents/Info.plist`,
`Contents/Resources/`) and signs at the end of the bundle step.

Key differences from Wails / Tauri:

- **No JIT entitlements needed.** Native Swift / AppKit does not
  embed WebKit / JavaScriptCore, so Hardened Runtime alone is
  sufficient. **Do not** copy `entitlements-wails.plist` into the
  project. Call `codesign-darwin-app.sh` with the 3rd argument
  empty; the script then omits `--entitlements` entirely.
- **Manual bundle assembly.** Unlike Wails or Tauri, SPM does not
  produce an `.app` — the Makefile copies the binary, the icon, and
  a templated `Info.plist` into the bundle structure itself.
- **No frontend pipeline.** Skip `npm install`, `vite build`, etc.

`Info.plist` (at the project root) uses Makefile-substituted
placeholders:

```xml
<key>CFBundleExecutable</key>       <string>${APP_NAME}</string>
<key>CFBundleIdentifier</key>       <string>${BUNDLE_ID}</string>
<key>CFBundleShortVersionString</key><string>${VERSION}</string>
<key>CFBundleVersion</key>          <string>${VERSION}</string>
```

`Makefile`:

```makefile
APP_NAME   := <CamelCase-name>
NAME       := <kebab-name>          # repo/command name — used for the archive name
BUNDLE_ID  := jp.nlink.<kebab-name>
VERSION    := $(shell git describe --tags --always --dirty 2>/dev/null || echo "0.1.0")
BUILD_DIR  := .build/release
DIST_DIR   := dist
APP_BUNDLE := $(DIST_DIR)/$(APP_NAME).app

CODESIGN_IDENTITY ?= Developer ID Application
NOTARY_PROFILE    ?= nlink-jp-notary
CODESIGN_SCRIPT   := scripts/codesign-darwin-app.sh
NOTARIZE_SCRIPT   := scripts/notarize-darwin-app.sh

build:
        @mkdir -p $(DIST_DIR)
        swift build -c release

build-app: build
        @rm -rf $(APP_BUNDLE)
        @mkdir -p $(APP_BUNDLE)/Contents/MacOS
        @mkdir -p $(APP_BUNDLE)/Contents/Resources
        @cp $(BUILD_DIR)/$(APP_NAME) $(APP_BUNDLE)/Contents/MacOS/
        @# The debug records name every source by absolute path; before signing.
        @strip -S $(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)
        @sed 's/$${VERSION}/$(VERSION)/g; s/$${BUNDLE_ID}/$(BUNDLE_ID)/g; \
              s/$${APP_NAME}/$(APP_NAME)/g' Info.plist > $(APP_BUNDLE)/Contents/Info.plist
        @cp icon.icns $(APP_BUNDLE)/Contents/Resources/icon.icns
        @$(CODESIGN_SCRIPT) $(APP_BUNDLE) "$(CODESIGN_IDENTITY)"

package: build-app
        @$(NOTARIZE_SCRIPT) $(APP_BUNDLE) "$(NOTARY_PROFILE)"
        @cd $(DIST_DIR) && /usr/bin/ditto --norsrc --noextattr -c -k --keepParent \
                $(APP_NAME).app $(NAME)-$(VERSION)-darwin-arm64.zip

verify-release:
        @test -f "$(APP_BUNDLE).notarized" || { \
                echo "verify-release: FAIL — $(APP_BUNDLE) has no notarization marker."; \
                echo "  make package must end with '[notarize-app] ...: Accepted and stapled'. Do not upload."; \
                exit 1; }
        @xcrun stapler validate $(APP_BUNDLE)
        @test -f "$(DIST_DIR)/$(NAME)-$(VERSION)-darwin-arm64.zip" || { \
                echo "verify-release: FAIL — release zip missing"; exit 1; }
        @scripts/verify-app-zip.sh "$(DIST_DIR)/$(NAME)-$(VERSION)-darwin-arm64.zip"
        @scripts/verify-build-paths.py $(DIST_DIR) "$(VERSION)"
        @echo "verify-release: OK ($(VERSION) — marker present, ticket stapled)"
```

Notes:

- The codesign call has only two arguments
  (`$(APP_BUNDLE) "$(CODESIGN_IDENTITY)"`) — the entitlements arg is
  omitted intentionally.
- Non-sandboxed Swift apps can read/write files, talk to localhost
  HTTP, and access the Keychain without any entitlements. Only add
  entitlements if you genuinely need a sandbox-protected capability
  (microphone, location, etc.).
- If you need Apple Events / scripting access, that's a per-app
  entitlement and a Hardened Runtime exception
  (`com.apple.security.cs.disable-library-validation` etc.) — write
  a project-local `scripts/entitlements.plist` and pass it as the
  3rd arg to `codesign-darwin-app.sh`.

### Starting a new GUI app

When scaffolding a new `.app`-bundle project, the signing wiring is
the same minimal sequence regardless of framework:

1. **Pick the framework first** (Wails / Tauri / Swift SPM) — that
   determines which subsection above applies and which entitlements
   template (if any) to copy.
2. **Copy the templates into `scripts/`** (project root, never under
   `app/` or `src-tauri/`):

   ```sh
   mkdir -p scripts
   cp ~/works/nlink-jp/.github/templates/codesign-darwin-app.sh scripts/
   cp ~/works/nlink-jp/.github/templates/notarize-darwin-app.sh  scripts/
   cp ~/works/nlink-jp/.github/templates/verify-app-zip.sh       scripts/
   cp ~/works/nlink-jp/.github/templates/verify-build-paths.py   scripts/
   chmod +x scripts/codesign-darwin-app.sh scripts/notarize-darwin-app.sh scripts/verify-app-zip.sh scripts/verify-build-paths.py
   # WebKit-based frameworks only:
   cp ~/works/nlink-jp/.github/templates/entitlements-wails.plist scripts/entitlements.plist
   ```

3. **Add the `Makefile`** (or `app/Makefile` for Wails) using the
   template for the chosen framework above. Keep
   `CODESIGN_IDENTITY ?= Developer ID Application` and
   `NOTARY_PROFILE ?= nlink-jp-notary` as defaults — those are the
   only sane org-wide values and they leak no personal info.
4. **For Tauri**, also update `src-tauri/tauri.conf.json`:

   ```json
   "bundle": {
     "macOS": {
       "entitlements": "../scripts/entitlements.plist"
     }
   }
   ```

5. **Run `make package` once** and confirm
   `spctl --assess --type execute <app>.app` returns
   `source=Notarized Developer ID`. That's the only release gate that
   matters; the rest is cosmetic.
6. **Document signing state in the README**. The convention text is
   one of:

   - `> macOS releases are **Developer ID signed and
     Apple-notarized** (stapled). They launch without Gatekeeper
     prompts and work offline.`
   - For mixed-platform releases where Windows / Linux stay
     unsigned, say so explicitly so users aren't surprised by
     SmartScreen / no-signature warnings on the other OSes.

7. **Do not commit any user-private values** — see "What does NOT
   go in the repo" earlier in this section. The team ID, signing
   identity name, and notary key ID belong in the developer's
   keychain, never in the source tree.

Reference projects (one per framework, look at these when in doubt):

| Framework | Reference project |
|---|---|
| Wails | [shell-agent-v2](https://github.com/nlink-jp/shell-agent-v2) (archived; no active Wails app) |
| Tauri | [mail-analyzer-gui](https://github.com/nlink-jp/mail-analyzer-gui) |
| Swift SPM | [instant-translate](https://github.com/nlink-jp/instant-translate) |
| Go CLI (for contrast) | [splunk-cli](https://github.com/nlink-jp/splunk-cli) |

### Why this matters

- **Trust UX for end users** — public release binaries that
  require manual Gatekeeper bypass tell every downloader "you're
  running an unsigned binary." Notarized binaries are the
  contemporary baseline for macOS distribution.
- **Sync-friendly local execution** — recent macOS versions
  SIGKILL ad-hoc-signed binaries that carry the
  `com.apple.provenance` xattr (added by Dropbox / iCloud /
  OneDrive FileProvider extensions). Developer ID signed
  binaries are portable across the sync boundary; ad-hoc are not.
- **Future-proofing** — Apple has tightened Gatekeeper's
  treatment of ad-hoc signatures in successive macOS releases.
  Developer ID + Notarization is the only path that's stable
  across future tightening.

---

## Repository About

Every repository must have its **About** metadata configured at creation time.
This metadata is displayed on the GitHub repository page and used for search
and discovery.

**Required fields:**

1. **Description** — A concise one-line summary of what the repository does.
   Set via `gh repo edit --description "..."` or the GitHub web UI.

2. **Topics** — Relevant keywords for discoverability.
   Set via `gh repo edit --add-topic <topic>`.

**Topic guidelines:**

- Include the primary language(s): `golang`, `python`, `bash`
- Include the problem domain: `cli`, `chatops`, `cybersecurity`, `llm`, etc.
- Include key technologies or services: `slack`, `gemini`, `duckdb`, etc.
- Use lowercase, hyphen-separated words (GitHub enforces this)
- Keep the total count reasonable (3–8 topics)

**When to update:**

- At repository creation (part of the scaffold checklist)
- When the project scope, language, or key dependencies change significantly
- When adding major new features that warrant additional topics

---

## Archiving a Repository

When a tool is retired or superseded:

1. Archive on GitHub: `gh repo archive nlink-jp/<tool-name>`. Released assets
   stay downloadable; the repo becomes read-only.
2. Move it out of its series umbrella into `archive-series`:
   ```bash
   git -C <series>-series submodule deinit -f -- <tool-name>
   git -C <series>-series rm -f -- <tool-name>
   git -C archive-series submodule add \
     https://github.com/nlink-jp/<tool-name>.git <series>/<tool-name>
   ```
   Move its catalog row from the series README into the `archive-series`
   README, and drop it from the series `CLAUDE.md` tree.
3. If it was a listed tool, update the org profile README and the
   `nlink-web-site` catalog (see Release Checklist step 10).
4. Switch the notification subscription from watching to ignoring —
   an archived repo cannot receive issues/PRs, so a lingering watch is noise:
   ```bash
   gh api -X PUT /repos/nlink-jp/<tool-name>/subscription -F ignored=true
   ```
5. Search the other repositories for the tool. A link into the umbrella
   (`github.com/nlink-jp/<series>-series/tree/main/<tool-name>`) breaks once the
   submodule leaves it — point it at `github.com/nlink-jp/<tool-name>`. The
   setup guides under `docs/` (getting-started, setup-*) list tools to install;
   drop or replace the archived one there too. ADRs, RFPs and changelogs are
   records of their time and stay as written.

**Why the move matters.** An archived repo is read-only, so every org-wide
sweep that walks its umbrella does work that can never be committed — and a
local scan cannot tell the repo is dead, because GitHub is the only authority.
Inside `archive-series` the directory answers both "is this alive?" and "which
series was it?" without a network call.

`check-org.sh` treats GitHub's archived state as authoritative: check 5e fails
when an archived repo is still registered in an active series umbrella, and
template-drift checks skip archived repos wherever they are found.

---

## Authentication

Credentials must never be stored in source code. Supported mechanisms in priority order:

1. **OS keychain** (recommended for interactive use): store tokens via system keyring APIs.
2. **Environment variables**: `<SERVICE>_TOKEN`, `<SERVICE>_API_TOKEN`, etc.
3. **`.env` file** in the working directory (loaded at startup, `.gitignore`d).
4. **Config file** at `~/.config/<tool>/config.{toml,yaml,json}` (sensitive fields only).

Config files that may contain secrets must warn on insecure permissions
(`perm & 0077 != 0`):

```
Warning: config file <path> has permissions <octal>; expected 0600.
  The file may contain credentials. Run: chmod 600 <path>
```

---

## Security

### Principle

Security is the **highest priority** — above features, above deadlines,
above convenience. A security violation in a public repository is
**irreversible** (git history is cached, forked, and indexed). Prevention
is the only acceptable strategy.

### Never commit protected information to public repositories

The following must **never** appear in committed files:

- **Personal information (PII)** — real names, email addresses, usernames,
  employee IDs, or any data that identifies a specific individual. Use
  generic placeholders (`nlink-jp maintainers`, `user@example.com`) instead.
- **GCP project IDs, project numbers** (e.g. `my-project-123456`)
- **Service account emails** (e.g. `sa@project.iam.gserviceaccount.com`)
- **API keys, tokens, passwords** (e.g. `xoxb-...`, `sk-...`, `AIza...`)
- **Bucket names, database connection strings** that reveal infrastructure
- **IP addresses, internal hostnames, account IDs**

This applies to all committed content: source code, documentation, ADRs,
commit messages, PR descriptions, and configuration templates. Content from
external sources (emails, tickets, logs) must be sanitized before inclusion.

**How to handle deployment configuration:**

1. Committed files use **placeholder values only** (`PROJECT_ID`, `BUCKET_NAME`,
   `SA_EMAIL`). These serve as templates.
2. Local overrides use the `.local.*` suffix (e.g. `cloudrunjob.local.yaml`)
   and are **excluded by `.gitignore`**.
3. Runtime values are injected via **environment variables** or
   **Secret Manager** — never baked into images or committed to source.

```
deploy/
  cloudrunjob.yaml         ← template with placeholders (committed)
  cloudrunjob.local.yaml   ← real values (gitignored, never committed)
  topics.toml              ← non-sensitive config (committed)
```

**`.gitignore` must include:**

```gitignore
# Local deployment overrides (contain environment-specific values)
deploy/*.local.*
*.local.yaml
*.local.toml
*.local.json
```

### Pre-commit secret detection

Every repository should detect accidentally committed secrets **before
they reach the remote**. Use one or more of:

1. **Pattern-based `.gitignore`**: exclude `*.local.*`, `.env`, `config.toml`
2. **Pre-commit hook**: scan staged files for patterns matching project IDs,
   tokens, or service account emails
3. **CI-level scanning**: run `gitleaks`, `truffleHog`, or equivalent in CI

Example pre-commit hook pattern (add to `.git/hooks/pre-commit`):

```bash
#!/bin/bash
# Block commits containing likely secrets
PATTERNS='xoxb-|xoxp-|sk-ant-|AIza|\.iam\.gserviceaccount\.com|AKIA[A-Z0-9]'
if git diff --cached --diff-filter=ACM | grep -qE "$PATTERNS"; then
  echo "ERROR: Possible secret detected in staged files."
  echo "Review with: git diff --cached | grep -E '$PATTERNS'"
  exit 1
fi
# Block go.mod local replace directives (leaks local paths)
if git diff --cached --diff-filter=ACM -- '*/go.mod' 'go.mod' | grep -qE '^\+.*replace.*=>.*/(Users|home)/'; then
  echo "ERROR: go.mod contains local replace directive (leaks local paths)."
  echo "Use a published version instead of a local path."
  exit 1
fi
```

### go.mod local replace directives

**Never commit `replace` directives with local filesystem paths** to public
repositories. A line like `replace foo => /Users/alice/src/foo` leaks the
username, OS, and directory structure.

- Use published module versions (e.g., `github.com/nlink-jp/nlk v0.5.1`)
- If a local replace is needed during development, remove it before committing
- `check-org.sh` (check 8) scans for this automatically

### Local paths in any tracked file

`go.mod` is not the only place a home directory escapes. A sweep in 2026-08
found them in a config example, a Go RFP, an ADR's pasted tool output, a Swift
test fixture, a shell script, and a changelog entry describing the removal of
exactly this kind of leak. **Write example paths with a placeholder** —
`/Users/you/…` is what most of these repos already use.

`check-org.sh` (check 11) scans every tracked file of every submodule. It
matches **the account name of the machine running it**, not a list of
"suspicious-looking" names: docs and tests legitimately contain `/Users/test`,
`/Users/tester`, `/Users/yourname` and `/home/u`, and a check that flags those
is a check nobody reads. The trade is stated plainly — a username belonging to
someone else's machine is not detected.

Release archives are not tracked files, and leak the same thing through the
compiler: see [§Build paths in release archives](#build-paths-in-release-archives).

### README status prose

**Do not describe release status in prose.** Whether something has shipped is
already conveyed by whether the README gives install instructions, and a version
number in prose is a second copy of what `git tag` already answers.

Nothing in the release procedure reads a README banner, so "not released yet" —
true the moment it is written — survives every release that disproves it. Three
repos were found saying it after shipping; one had shipped four times and
printed its own `brew install` two lines below the banner.

`check-org.sh` (check 12) fails when a repo has a GitHub release and its README
still claims otherwise. "Pre-release gates" and "pre-release smoke test" name a
procedure, not a status, and deliberately do not trip it.

### Machine state is borrowed

**This is a security rule, of the same rank as never committing protected
information.** A change to a machine's state that nobody announced is state
its owner cannot account for — a registration, a permission, a device record
that will act on whatever later matches it. It is not hygiene, and it is not
undone by being cleaned up later.

The machines we work on — this one, a test machine reached over SSH, a VM — are
borrowed. **What can be done and what may be done are different questions.**
Trying files anywhere, `/tmp` included, is fine. Anything that changes a
setting or registers something — launching an app (Launch Services), a
permission (TCC), `defaults`, a login item, a Bluetooth pairing, a system
preference — is done only after:

- **announcing** what will change and how it will be removed, with a removal
  method checked to work (`tccutil reset <service> <bundle id>` resolves the id
  through Launch Services, so it fails once the app is unregistered or lives in
  `/tmp`);
- **recording** it when it is made;
- **removing** it at the end of the test — not the end of the project — and
  verifying that it is gone: for a macOS app, the permission, then the
  registration, then the files.

"Harmless" is not a reason to leave something: a record left behind changes
behaviour for whatever later matches it, and a discarded project leaves no
trail to diagnose it by.

Why (2026-09-25): m5-notify-deck left Launch Services registrations, Bluetooth
permissions and a keyboard-type record on the development Mac, and a signed
app, its logs, its registration and its permission on the test MacBook Air —
none announced, none recorded, found only because the project's withdrawal
forced a clean-up, which then failed on the order of removal (ADR-023).

### Incident response for accidental secret exposure

If secrets or environment-specific values are pushed to a public repository:

1. **Immediately rotate** all exposed credentials (tokens, keys, passwords)
2. **Rewrite git history** using `git-filter-repo --replace-text` to remove
   the values from all commits, then `git push --force`
3. **Update submodule pointers** in all umbrella repositories (hashes change)
4. **Document the incident**: what was exposed, for how long, what was rotated
5. **Add the pattern** to pre-commit hooks to prevent recurrence

> History rewriting removes values from the repository, but cached copies
> may persist in GitHub's CDN, forks, or search engine caches for days.
> Credential rotation is therefore **mandatory** regardless of how quickly
> the history is rewritten.

### Additional security requirements

- Config files with credentials must check permissions on load (see [Authentication](#authentication)).
- Tools that transmit credentials over unencrypted HTTP must warn on stderr.
- Dependencies must be kept up to date; run `govulncheck` (Go) or `uv audit` (Python)
  as part of the quality gate.
- For the full security patch workflow, refer to the series-level security patch process
  documentation.

---

## CHANGELOG and Versioning

Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) +
[Semantic Versioning](https://semver.org/).

Section categories: `Added`, `Changed`, `Fixed`, `Removed`, `Security`, `Docs`, `Internal`.
Prefix breaking changes with **Breaking:**.

Version bumps:
- Breaking API change → **minor** version while in `0.x` series.
- Security-only fix → **patch** version.

---

## Documentation Conventions

- Primary documentation in **English**.
- Japanese translation (`README.ja.md`, `docs/ja/`) maintained in parallel where applicable.
- `README.md` sections (in order): description → features → installation → configuration →
  usage → building → documentation links.
- Stale documentation is a bug.

---

## Umbrella Repositories

Every series is an umbrella repository: a catalog of git submodules, one
per project. Umbrellas follow one standard file set
([ADR-005](adr/005-umbrella-standardization.md)):

| File | Role |
|------|------|
| `README.md` | **The catalog** — one row per submodule (linked name + one-line description). Rows for former members only when explicitly labeled (moved / renamed / graduated). |
| `CLAUDE.md` | Org-rules header (this document, linked) + series-specific rules |
| `AGENTS.md` | Umbrella workflow only — clone/update/pointer-bump commands and gotchas. Never a second catalog: it links to README.md. |
| `.gitignore` | `.claude/settings.local.json` exclusion |

Optional series extensions: a series-level `CONVENTIONS.md` and `docs/`.

Umbrellas do **not** carry `README.ja.md`, `CHANGELOG.md`, `LICENSE`,
`Makefile`, or `tests/` — those belong to the tool repositories. Umbrellas
mint no tags or releases. A `LICENSE` would be actively misleading: it cannot
cover the submodules, whose licences are not uniform.

`archive-series` is the one umbrella holding no active work. It collects the
projects that are archived on GitHub, grouped by the series each came from
(`archive-series/<series>/<project>`). It keeps the same file set, is skipped
by `clone-all.sh` unless `--with-archive` is passed, and is not walked by the
per-series checks in `check-org.sh`.

`check-org.sh` enforces the required files, that every submodule appears in
`README.md`, and that all `.gitmodules` URLs are HTTPS.

---

## Working with Submodules

All series (chatops-series, cli-series, cybersecurity-series, lab-series,
lib-series, lite-series, skills-series, util-series) manage projects as
git submodules, as does `archive-series` — though nothing there is writable. Submodule
checkouts are in **detached HEAD** state by default. Making commits in
detached HEAD state produces orphaned commits that are lost when you
switch to a branch.

**Always check out the main branch before making any changes inside a submodule:**

```bash
cd <umbrella-repo>/<project>
git checkout main
git pull
# make changes, commit, push as normal
```

> **Common mistake:** forgetting `git checkout main` before editing leads
> to commits on detached HEAD. The commit exists in reflog but is not on
> any branch and `git push origin main` reports "Everything up-to-date".
> Recovery: `git checkout main && git cherry-pick <commit-hash>`.

**After releasing a submodule project, update the umbrella pointer** to the
published commit, without touching the submodule's working tree:

```bash
cd <umbrella-repo>
git -C <project> fetch origin
git -C <project> log --oneline origin/main..HEAD   # listed = someone's unpushed work
sha=$(git -C <project> rev-parse origin/main)
git update-index --cacheinfo 160000,"$sha",<project>
git commit -m "chore: update <project> submodule pointer to vX.Y.Z"
git push
```

Another session may be working in the same checkout. `git add <project>`
records whatever the submodule's HEAD is, which can be a commit that exists
nowhere else, and `git submodule update --remote` moves that session's checkout
to a detached HEAD. After `update-index`, run `git commit` with no path and no
`-a`: both take the pointer from the working tree and undo it. While the other
session's work is in progress the umbrella shows ` M <project>`, and
`check-org.sh` reports its working tree as dirty; that is its state, not a
failed update.

Skipping the pointer update leaves the umbrella repo pointing at a stale commit.
Run `check-org.sh` after the update to verify.

---

## Homebrew Tap Distribution

nlink-jp's macOS tools are distributed through a Homebrew tap,
[`nlink-jp/homebrew-tap`](https://github.com/nlink-jp/homebrew-tap) — Apple
Silicon only, prebuilt binaries. Users install with:

```sh
brew tap nlink-jp/tap
brew install nlink-jp/tap/<name>          # Go CLI (formula)
brew install --cask nlink-jp/tap/<name>   # notarized GUI (cask)
```

### Principle: prebuilt, never source-built

The tap installs the **already signed + notarized** `darwin-arm64` release zip
as-is (`url` + `sha256` → `bin.install` / `app`). Building from source would
strip the Developer ID signature; installing the notarized asset preserves it,
so `spctl -a` reports `source=Notarized Developer ID` even on a clean machine.

### Formulae declare no `version`; casks do

A formula's `url` carries the version literally, so Homebrew scans it from
there and restating it is what `brew audit --online` reports as *"version X is
redundant with version scanned from URL"*. `formula.rb.tmpl` therefore emits no
`version` line.

A cask's `url` interpolates `#{version}` instead of spelling it out, so there
the declaration is what *defines* the version and must stay. This asymmetry
between the two templates is deliberate — do not "fix" one to match the other.

### Eligibility

Only tools that ship a signed + notarized single macOS arm64 binary or `.app`:

| Class | Distribution | Examples |
|---|---|---|
| Go CLI | formula | `gem-search`, `llm-cli`, MCP servers |
| notarized GUI | cask | `csv-editor` (Wails), `*-gui` (Swift), `mail-analyzer-gui` (Tauri) |

**Not eligible** (use their native channel): Python/uv tools (`uv tool install`),
embedded firmware (M5Stack), pure-bash tools — they produce no signed single
binary, so the tap's core value (notarization preservation) does not apply.

### Distributed generation (`make brew`)

Each eligible repo generates **its own** formula/cask at release time from the
real build artifact — no central manifest, no cross-repo sweep, so the
version/sha256 can never drift from what shipped. The generator is a vendored
shell script, symmetric with the signing scripts.

**Reference templates** in `templates/`:

| File | Purpose |
|---|---|
| `gen-brew.sh` | Parse name/version from the release zip, compute sha256, render the formula/cask, write + commit + push into the local tap checkout. `--print` / `--no-push` supported. |
| `formula.rb.tmpl` / `cask.rb.tmpl` | Formula (Go CLI) / cask (GUI) templates — arm64-only, prebuilt. |
| `release-brew.mk` | Minimal Makefile hook (`include` + a few vars). Adds `make brew` / `make brew-print`; the `package` target is never modified. |

**Per-project integration** — vendor the assets into `scripts/` and add the hook:

```makefile
# formula (Go CLI):
BREW_KIND := formula
BREW_DESC := One-line description of the tool
include scripts/release-brew.mk

# cask (notarized GUI): also set
#   BREW_NAME := $(APP)              # if the repo uses APP, not BINARY
#   BREW_APP  := $(APP).app
#   BREW_BUNDLE_ID := com.example.name
#   BREW_MACOS_FLOOR := :tahoe       # only if the app needs newer than :big_sur
```

Overrides for the uncommon cases: `BREW_REPO` (repo slug != tool name; no
active repository uses it since `markdown-viewer`, which shipped `mdv`, was
archived); `BREW_ZIP` (when `VERSION` lacks a leading `v`, e.g. Tauri's
package.json version); `GEN_BREW := ../scripts/gen-brew.sh` (when the Makefile
lives in `app/`). A repo whose release is a versioned-
directory bundle (e.g. `slack-router`) does not fit the flat template and is
hand-maintained instead.

### Formula/cask conventions (from `brew audit` / `brew style`)

- `version`: a formula declares none — Homebrew scans it from the literal
  version in `url`, and `brew audit --online` flags a declaration as redundant.
  A cask declares it, **before** `url` (`version`, `sha256`, blank line, `url`,
  `name`, `desc`, `homepage`): that is the stanza order `brew style` enforces
  via `Cask/StanzaOrder`, and its `url` interpolates `#{version}`. See
  "Formulae declare no `version`; casks do" above.
- `depends_on arch: :arm64`; formulae add `depends_on :macos`, casks use
  `depends_on macos:` with the floor from `BREW_MACOS_FLOOR` (default
  `:big_sur`; set it in the repo Makefile when the app requires newer, e.g.
  `instant-translate` needs `:tahoe` for the Translation API). **For a Swift
  app the floor is the deployment target in `Package.swift`, and
  `check-org.sh` holds the published cask to it** (check 12b): the default is
  wrong for every such app, nothing fails when it is — Homebrew installs an
  app that will not launch — and ten casks stood that way, two re-issued after
  the lesson was written down. Use Homebrew's symbol, not the marketing name
  (`brew ruby -e 'puts MacOSVersion::SYMBOLS'`); a macOS release the script has
  no symbol for fails the check rather than switching it off.
- `desc`: < 80 chars, no leading article, must not start with the tool name,
  write "command-line" not "command line", and casks omit "macOS"/"Mac".
- **A CLI must answer `--version`.** The generated formula's `test` block runs
  `<name> --version`, so a tool offering only a `version` subcommand exits
  non-zero, `shell_output` raises, and `brew test` fails. `brew install` still
  succeeds, which is why this surfaces only after the tool is in the tap — it
  went unnoticed in four tools until 2026-07-26. With cobra, set
  `rootCmd.Version = Version`; keep the flag's output identical to the
  subcommand's and pin both forms in a test (`cmd/version_test.go`).

### Verifying a tap release (no VM required)

Verification runs on the **local build machine** — a clean VM is an optional
extra, never a per-release gate. The notarization ticket is stapled (`.app`) or
checked online by Apple (CLI), so Gatekeeper's verdict does not depend on the
signing keys being absent from the machine.

- **GUI (`.app`)**: extract the shipped zip with `ditto -x -k` (Finder and
  Homebrew unpack the same way; a zip made without `--norsrc --noextattr`
  also breaks under a plain `unzip`, which `verify-app-zip.sh` refuses), then
  `xcrun stapler validate` and
  `spctl -a -t exec -vv` → `accepted, source=Notarized Developer ID`.
- **CLI**: `spctl -a -t exec` rejects bare binaries by design ("not an app"), so
  check `codesign --verify --strict` + a Developer ID authority. To exercise the
  online notarization check, tag a copy as if downloaded and run it:
  ```sh
  cp dist/<binary> /tmp/qtest
  xattr -w com.apple.quarantine \
    "0181;00000000;manual;00000000-0000-0000-0000-000000000000" /tmp/qtest
  /tmp/qtest --version   # notarized → runs; un-notarized → Gatekeeper kills it
  ```
  (`brew install` strips quarantine, so this manual step is the formula
  equivalent of the cask's quarantined-`.app` Gatekeeper test.)
- **End-to-end after publishing**: `brew install nlink-jp/tap/<name>` (and
  `brew test`), then `codesign --verify` the installed binary to confirm the
  signature survived install.

A clean VM with no signing keys is a stronger one-off proof — used once to
validate the tap approach — but is **not** part of the routine release process.

### `check-org.sh` enforcement

Check 10 verifies every repo's vendored `scripts/gen-brew.sh` (and the templates
+ `release-brew.mk` it carries), plus the vendored `notarize-darwin-app.sh` and
`notarize-darwin.sh` (which write the `verify-release` marker; also checked
under `build-tools/` for repos whose `scripts/` is part of the shipped bundle),
matches the canonical copy in `.github/templates/`. Re-vendor after changing a
canonical template.

---

## Release Checklist

Before tagging a release, verify every item:

**Pre-release gates:**

- [ ] All tests pass (`make test` / `go test ./...` / `uv run pytest`)
- [ ] README.md and README.ja.md reflect current features and flags
- [ ] CHANGELOG.md has a dated entry for this version
- [ ] If inside a submodule: on `main` branch (not detached HEAD)
- [ ] `make vuln` passes on the release commit — run as step 2, before the
      tag (Go: `govulncheck` over every platform the release builds; Python:
      `uv audit` on the lock). Skills have no vulnerability target
- [ ] For macOS public releases: Developer ID cert + `nlink-jp-notary`
      keychain profile present on the build machine (see §Code Signing
      and Notarization). Builds without them produce ad-hoc-signed
      un-notarized zips that should NOT be published.
- [ ] Release archives follow §Release Archive Standard: name
      `<name>-v<version>-<os>-<arch>.<ext>`, canonical in-archive binary,
      darwin is **arm64-only** zip (no darwin-amd64, no `.dmg`).
- [ ] `verify-release` calls `scripts/verify-build-paths.py`, and the build
      keeps this machine's paths out (§Build paths in release archives);
      settle this before tagging — once tagged, a refusal costs the version
- [ ] Skill repos instead ship one `dist/<skill>-vX.Y.Z.zip`: unzip it and
      verify the zip root is the skill folder with `SKILL.md` directly
      inside (ADR-004). Code signing, notarization, and the per-platform
      archive matrix do not apply to skills.

**Release steps:**

The order is check, tag, build, verify — and only then create the Release.
A gate that stops after the Release exists leaves an empty Release and a spent
version number behind: on 2026-11-24 gem-query v0.6.2 was tagged and its
Release created, then `make package` stopped on an advisory published the day
before, and the fix shipped as v0.6.3 with v0.6.2 left empty.

1. Commit `chore: release vX.Y.Z` (do not push yet)
2. Run `make vuln` on that commit. A finding stops the release here, before
   the version is spent: undo the unpushed release commit
   (`git reset --soft HEAD~1`), fix the finding in its own commit, and commit
   the release again. Repositories with no vulnerability target (skills) skip
   this step
3. Tag and push: `git tag vX.Y.Z && git push origin main --tags`. The build
   reads its version from the tag (`git describe --tags`), so the tag comes
   before the build
4. Build all platforms and notarize darwin builds in one shot:
   `make clean && make package`
   - Go CLI projects: the darwin **arm64** zip is signed with Developer
     ID and notarized by Apple (no darwin-amd64); linux `.tar.gz` /
     windows `.zip` pass through unsigned (no platform signing applicable)
   - GUI projects (Wails / Tauri / Swift): the `.app` is deep-signed,
     notarized, and **stapled**, then shipped as a zipped `.app` (no
     `.dmg`). See §Code Signing → GUI app (`.app`) signing for framework
     specifics
   - Go projects: `package` runs `govulncheck` again first (`make vuln`) and
     stops on a finding — nothing is built. The advisory database can move
     between step 2 and here; if it does, fix the finding and release the
     next patch version. Do not build around the gate. No Release exists yet,
     so nothing empty is published
   - On a machine without credentials, the script falls back to
     ad-hoc + un-notarized — do not proceed past this step in that
     case
5. Verify the darwin signature + notarization (see §Code Signing →
   Verifying a release). Run `make verify-release` — it gates on the
   `.notarized` marker (written only on `status: Accepted`), plus
   `stapler validate` for GUI bundles and a marker-freshness test for
   CLI zips, so the notarize step's fail-open path cannot reach an
   upload. For CLI zips it then unpacks the zip, runs the packaged
   binary, and requires its `--version` to contain the tag; any of the
   three failing stops the release. For GUI bundles `spctl --assess`
   must return `source=Notarized Developer ID`, and `verify-app-zip.sh`
   must find the release zip free of `._` entries and holding the app icon
6. `gh release create` (no assets yet) — only once step 5 has passed.
   Projects that publish no assets (Python/uv tools) create it right after
   step 3
7. Upload zips one by one (`gh release upload`)
8. For tap-eligible tools (Go CLI → formula, notarized GUI `.app` → cask),
   run `make brew` to generate this release's formula/cask from the built
   darwin-arm64 zip and push it to `nlink-jp/homebrew-tap`
   (see §Homebrew Tap Distribution). **Skipping this publishes a release
   nobody receives**: `brew upgrade` reads the formula, so the tag, the
   assets and every gate can be green while installs stay on the previous
   version. One tool sat two releases behind this way. `check-org.sh` now
   compares each tap entry against its repository's latest release, which
   is what catches the omission after the fact
9. Update umbrella submodule pointer
10. Update `nlink-jp/.github/profile/README.md` if new tool (keep the tool list
    alphabetical). Tool additions, archivals, and description changes must also
    sync the `nlink-web-site` catalog and the repository About metadata — the
    catalog has multiple surfaces and they drift independently
11. Feed any new reusable engineering knowledge from this work back to
    `nlink-jp/knowledge` (see §Consult and feed the knowledge base)
12. Run `check-org.sh` to verify all green. **If the tool you released is a
    CLI that a GUI bundles** (`CLI_BIN ?= ../<cli>/dist/...` in the GUI's
    Makefile — six GUIs do), the release is not delivered to that GUI's users
    until the GUI is rebuilt and released too: bump its `CLI_VERSION`, build
    it right after the CLI's `make package`, and release it. Check 16 fails
    until you do. Decide this from the GUI's packaging step, not from whether
    its code happens to call the CLI dynamically

A release is complete when the artifact is published, installable at the
version it claims, and the umbrella and catalogs say so. **Which machine is
running which build is not part of it.** These are development repositories:
an agent holding an older binary is the normal state of a working machine, not
an outstanding defect, and treating it as one imports an operations
requirement that does not exist here. If a tool ever answers something you
have already fixed, `.github/scripts/stale-running-images.sh` says which
resident processes are still holding a replaced binary — a debugging aid for
that specific confusion, not a step in this checklist.

---

## `check-org.sh` — Organization Health Check

`check-org.sh` is the automated compliance verifier for all series repositories.
It lives at `.github/scripts/check-org.sh` and should be run after releases,
submodule updates, and scaffold creation.

**Usage:**

```bash
.github/scripts/check-org.sh [DEST_DIR]
```

**Fetching:** before any check runs, every cloned series umbrella and each of
its submodules is fetched from `origin`, 8 at a time, each fetch writing only
its own repository (`--no-recurse-submodules`). The remote-sync and
submodule-pointer checks then read those refs. A repository that could not be
fetched, or has no remote branch to compare with, is reported as NOT checked and
the run is INCOMPLETE — it is never compared against a stale or missing ref.

**GitHub listing:** one `gh repo list nlink-jp` answers which repositories are
archived, which have a release, and each one's latest release tag. When it is
unusable — `gh` absent, the call failing (offline, not logged in), an empty
listing, or one as long as its limit (`ORG_LIST_LIMIT`, 1000), where `gh` stops
without saying so — the run says so once, the checks that need it are NOT
checked, and the result is INCOMPLETE. They never pass on a listing they did not
have.

**What it checks (per series):**

| # | Check | What it catches |
|---|-------|-----------------|
| 1 | Remote sync | Local HEAD diverged from `origin/main` |
| 2 | Clean working tree | Uncommitted or untracked files |
| 3 | `.gitignore` coverage | Missing `.claude/settings.local.json` exclusion |
| 4 | No tracked secrets config | `.claude/settings.local.json` in git index |
| 5 | `CLAUDE.md` presence | Missing series-level `CLAUDE.md` |
| 5e | Archived repo misfiled | A repo archived on GitHub is still registered in an active series umbrella — move it to `archive-series` (§Archiving a Repository) |
| 6 | Build conventions | `make build` outputting to root or `bin/` instead of `dist/`; bare binary names in `.gitignore`; missing `dist/` in `.gitignore` |
| 7 | Secret scanning | Tracked files containing likely secrets (service accounts, tokens, API keys) |
| 8 | go.mod local replace | `replace` directives with local filesystem paths (leaks username/directory structure) |
| 9 | HTTPS URLs | `.gitmodules` using SSH instead of HTTPS |
| 10 | Vendored release-tooling assets | A repo's vendored `scripts/gen-brew.sh` (or the formula/cask template, `release-brew.mk`, `notarize-darwin-app.sh`, `notarize-darwin.sh`, `verify-build-paths.py` — the last three also under `build-tools/` — or `verify-app-zip.sh`) drifted from `.github/templates/` (see §Homebrew Tap Distribution and §Code Signing → Verifying a release) |
| 10b | Vendored skill validator | A skill repo's `tests/validate-skill.sh` drifted from `.github/templates/validate-skill.sh` (ADR-006 — edit the canonical, re-vendor into every skill repo) |
| 11 | Submodule pointers | Recorded commit differs from `origin/main` of submodule |
| 12 | Release archive naming *(planned)* | Latest release assets match `<name>-v<version>-<os>-<arch>.<ext>`; darwin is zip & arm64-only (no darwin-amd64, no `.dmg`/`.tar.gz` for darwin) |
| 13 | Language mirrors | A document with no counterpart (`README.md` ↔ `README.ja.md`, `docs/en/x.md` ↔ `docs/ja/x.ja.md`), a Japanese document without the `.ja.md` suffix, or (as a warning) a document in a flat `docs/` tree (§Documentation structure) |
| 16 | Bundled CLI | A GUI that copies a sibling CLI into its bundle must pin it (`CLI_VERSION`), and the pin must equal the CLI's latest release. A release build resolves the bundled copy first, so a CLI fix reaches that GUI's users only through a GUI release — this is what catches the follow-up being forgotten. The pin's presence is checked offline; comparing it needs the GitHub listing |
| 15 | Release gate form | A `verify-release` recipe that chains unzip / `--version` / `spctl` into one statement ending in `|| true`, so a zip that does not unpack exits 0 and the release uploads it. All 59 repositories carrying it were converted on 2026-09-21; this catches a hand-edited or pasted copy. Read from the `verify-release` recipe alone (its tab-indented lines and their continuations): an `exit $$rc` in another target does not count as closing it — web-fetch's `e2e` target has one, and its open gate passed while the whole Makefile was read. GUI (`.app`) gates are a different recipe and are not reported |
| 14 | Document references | A relative markdown link, in a tracked `.md`/`.toml`, pointing at a path that does not exist — resolved from the linking document's own directory — or a tracked document that could not be read, so a document left unread is never taken as one without links. Code spans, external schemes, absolute paths, anchors and vendored copies are exempt. Every document is read however many a repository has (lib-series/toml tracks 758) and whatever bytes it holds (toml-test's invalid-encoding cases are not UTF-8) |
| 17 | Linux archive metadata | A Makefile line that creates a tar archive without both `COPYFILE_DISABLE=1` (stops `._` AppleDouble members) and `--no-xattrs` (stops xattr pax headers), or without `--uid 0 --gid 0 --uname root --gname root` (tar records the builder's account otherwise), or a Makefile that creates one while its `verify-release` never lists with `--options 'tar:!mac-ext'` — a plain macOS listing folds `._` members away, so a `._` check over it cannot fire — or never reads the archives' pax headers (`pax_headers`, Python's `tarfile`): a grep of the decompressed stream also matches a bundled file that names the keywords. All 61 repositories archiving Linux builds were converted on 2026-09-23; this catches a pasted copy. Archived repositories are skipped |
| 18 | App zip gate | A Makefile that builds an `.app` (it runs `stapler validate`) whose `verify-release` recipe does not call `verify-app-zip.sh` on the release zip, or that has no `verify-release` at all. All 19 GUI repositories were given the call on 2026-09-27; this is what makes a new GUI carry it — m5-system-panel shipped iconless as a new repository, which a sweep of existing ones cannot reach. Read from the recipe alone, as in 15. Archived repositories are skipped |
| 19 | App zip metadata | A non-comment line of an `.app`-building Makefile that zips with `ditto` (`-c` and `-k`) without both `--norsrc` and `--noextattr`: the zip then carries `._` entries that break the bundle's seal under a plain `unzip` (18 of 19 GUI releases did; converted 2026-09-27). The producing-side counterpart of 18, as 17 is for tar. The temporary zip `notarize-darwin-app.sh` sends to Apple is not shipped and not checked. Archived repositories are skipped |
| 20 | Vulnerability gate | A Makefile beside a `go.mod` (at the repository root or one directory down — a Wails project keeps both under `app/`) whose release target does not reach `govulncheck`. A release target is `package`, and any other target whose recipe notarizes (`notarize-darwin*.sh`, `notarytool`): slack-router releases through `release`, lite-rag through `dist-darwin`. It reaches `govulncheck` when it, or anything it depends on however indirectly, has a recipe line whose command is `govulncheck` or `$(GOVULNCHECK)` — after any `NAME=value` words setting its environment, and on any line of a continued recipe, so the per-platform loop counts; an `echo` naming it, the `go install` that fetches it and a call hidden behind another command (`cd app && govulncheck`) do not count. All 79 such Makefiles carry the gate since 2026-11-14, when the reading was compared with `make -n <target>` on every one and agreed; this is what makes a new repository, or a rewritten Makefile, carry it. It says the gate is wired, not that the tree is clean today — it does not run `govulncheck` — and it does not judge which platforms the gate scans. A library has no release target and is not reported. Archived repositories are skipped |
| 22 | Build-path gate | A Makefile whose `verify-release` recipe does not call `verify-build-paths.py`. Read from the recipe alone, as in 15. It says the gate is wired; what the archives hold is the gate's own to judge. Archived repositories are skipped |

**Org-level checks (outside the series loop):**

| Check | What it catches |
|-------|-----------------|
| `knowledge` standalone repo | Missing local clone; `docs/en` / `docs/ja` file sets drifting apart; a document without a catalog row in `README.md` / `README.ja.md` (ADR-015); a heading at the wrong depth in `docs/{ja,en}/*.md` — every file has `##` chapters holding `###` entries, so each `##` must be followed directly (blank lines aside) by a `###` entry, no `###` may precede the first `##`, and a file with no `###` (every entry at `##`) fails. A chapter is told from an entry by what follows it, not by the entry's first words, which are sometimes prose. Also a translation whose sequence of heading levels differs from its original's. Lines inside a fence are not headings. Entries appended at `##` to chaptered files had broken the chapter structure of six files, and eight files had no chapters, when it was added (2026-11-19) |
| `homebrew-tap` currency | A formula or cask pointing at anything other than its repository's latest release — i.e. a release step 8 (`make brew`) that was skipped, so `brew upgrade` still installs the previous version. Also fails on a formula whose version cannot be read. Needs the GitHub listing; a repo with no visible release is not drift, and is not counted as pointing at its release either |
| Published binaries | A Go binary in a latest release — any platform's archive, or the CLI inside a GUI's `.app` — that `govulncheck -mode=binary` finds a known vulnerability in, when a fix is published: release the tool again, built with the fixed Go or module. Check 20 cannot see this, because it judges the source with the Go installed today; on 2026-12-31 every check was green while 53 tools' releases carried the advisories of an older Go. A finding nobody has fixed is reported, not failed. A finding means the function is in the binary, not that it is called. Run by `scripts/published-vulns.py`: an archive is read from the repository's `dist/` when its sha256 is the published one and downloaded otherwise, and what the scan needs is kept by sha256 in `~/Library/Caches/nlink-jp-published-vulns`, so a later run downloads only new releases (about 25 s for 303 archives). An asset that cannot be read, or an unreachable GitHub or vulnerability database, is NOT checked and the run INCOMPLETE. A new Go security release can therefore turn this check red with no change of ours |
| `pathguard` consumers | A module requiring `nlink-jp/pathguard` at anything other than its latest tag (a fix to the path judgement reaches a server only through its dependency); a consumer spelling a credential-floor entry in its own non-test Go code (a copy of the list, which is how the nine drifting copies began); a consumer calling `pathguard.Forms` (a path's place is `pathguard.Where`: the last of `Forms` is a middle hop when a chain of links returns to an earlier spelling); gem-agent's or lagent's `internal/sandbox/lane.go` lists differing from pathguard's `testdata/runtime-lists.json`, compared with `go/ast` by `scripts/runtime-lists.go` (ADR-022). Needs `go` for the last part |
| TOML decoding | A module whose `go.mod` requires `github.com/BurntSushi/toml` or `github.com/pelletier/go-toml` directly, or marks it `// indirect` while its own Go code imports it (ADR-026: read TOML with `nlink-jp/toml`). A module that receives one only through another third-party dependency is reported, not failed (no active module does since markdown-viewer, through viper, was archived); vendored trees, a repository-local module cache (`.go/`) and `third_party/` are not the module's own code |

**Exit code:** `0` only if every check ran and passed; `1` if any check fails or
anything was not checked (the summary then says INCOMPLETE).

**A run that stops:** when a child process dies of a signal, or a command fails
where nothing handles it, the run ends there and says in which section and why.
That section counts neither as passed nor as failed, whatever it had printed, and
the result is INCOMPLETE. The script uses no process substitution (`< <(…)`), and
its test refuses one: macOS's bash 3.2 damages its own memory when a function
collects enough of them to reach descriptor 256, every child it starts afterwards
dies, and a process substitution has no status to tell that from "nothing found"
— on 2026-12-16 the MCP check printed `[OK]` over searches that had died. Capture
the list, look at its status, then read it (`survived` in the script).

**Not in `check-org.sh`:** anything about this machine's running processes.
This script judges repositories — their files, their history, their published
artifacts. What a long-lived agent process happens to be executing is a
property of the machine, and on a development machine it is not a defect at
all. `.github/scripts/stale-running-images.sh` answers that question when
debugging makes it relevant, deliberately outside the gate.

> Check 12 is documented here as the target; that `check-org.sh` check is
> a follow-up task (see §Release Archive Standard).
