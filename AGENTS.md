# AGENTS.md — nlink-jp Organization

You are working inside a repository that belongs to the **nlink-jp** organization.

**Read [`CONVENTIONS.md`](CONVENTIONS.md) before writing any code.**
It defines the mandatory rules for every project in this organization.
The sections below summarize the rules that are most commonly missed.

---

## Non-negotiable rules

### Tests are mandatory

> "Tests are not optional or deferred — write them alongside the implementation.
> A feature is not complete until it has tests."

- Write tests in the same commit as the implementation.
- Cover the happy path **and** relevant failure modes.
- Structure code so units can be tested in isolation (pure functions, injected dependencies).

### Documentation must stay in sync

- When behaviour changes, update `README.md` and `README.ja.md` in the same commit.
- Stale documentation is a bug.

### Never use `go build` directly — always use `make`

- **`go build` drops the binary in the current directory**, polluting the working tree
  and causing `untracked content` errors in the parent submodule.
- Always use `make build` (outputs to `dist/`) or `make build-all`.
- `go test ./...` is fine — it produces no stray binaries.

### Never aim a recursive rewrite at a relative path

`gofmt -w .`, `sed -i`, `prettier --write`, `black`, `ruff format` and friends
rewrite every file they can reach. Run from the wrong directory, they rewrite
other people's repositories. This has happened twice here — `gofmt -w .` from
the workspace root reformatted every Go file in every series.

- Prefer tools that stop at the module boundary: **`go fmt ./...`**, not
  `gofmt -w .`. Outside a module it fails harmlessly instead of ranging.
- When a tree-walking tool is genuinely needed, give it an **absolute path**.
- Do not rely on the working directory persisting between tool calls — it does
  not. Start each shell call with `cd /absolute/path &&`.
- A `PreToolUse` guard hook refuses these commands when the target is relative.
  Install it on every machine: `.github/scripts/install-claude-guards.sh`.
  If it blocks you, it is right — re-run with an absolute path.

Full details: [`CONVENTIONS.md` → Recursive rewrites](CONVENTIONS.md#recursive-rewrites-prefer-module-scoped-tools-and-install-the-guard)

### Never commit secrets or environment-specific values

This is the **highest priority rule**. All repositories are public.

- **Never commit**: project IDs, SA emails, API tokens, bucket names,
  account IDs, IP addresses, internal hostnames
- **Deployment config**: use placeholder values only (`PROJECT_ID`,
  `SA_EMAIL`, `BUCKET_NAME`). Local overrides use `.local.*` suffix
  (gitignored).
- **Before every commit**: mentally verify "does this diff contain
  any value that identifies my infrastructure?"
- **If exposed**: rotate credentials immediately, then rewrite history.

Full details: [`CONVENTIONS.md` → Security](CONVENTIONS.md#security)

### Never change a machine's state unannounced — a security rule of the same rank

Registrations, permissions, system settings and device records — on this
machine or a borrowed one — that nobody announced are state the owner cannot
account for. Cleaning up later does not undo the violation.

- Trying files anywhere (`/tmp` included) is fine. Changing a setting or
  registering something — app registrations, TCC permissions, `defaults`,
  login items, pairings — locally or on a remote machine, is announced first
  with a removal method checked to work.
- Record it when made; remove it at the end of the test and verify (macOS apps:
  permission → Launch Services → files). "Harmless" is not a reason to leave it.

Full details: [`CONVENTIONS.md` → Machine state is borrowed](CONVENTIONS.md#machine-state-is-borrowed) (ADR-023)

### Design from the documentation, never from conjecture

- Before designing or implementing against an API, a protocol or a standard,
  read its documentation (specification, API reference, platform guidelines)
  and name what the design relies on.
- What the documentation leaves open — a library's defaults, a stack's
  callbacks, an OS's reactions — is observed on the real system with the
  actual events logged. Reading source code gives a hypothesis, not a fact.
- A tool that is a protocol endpoint or appears to an OS as a device writes its
  state machine against the specifications before implementation (Phase 1
  item 7).

Full details: [`CONVENTIONS.md` → Design from the documentation, not from conjecture](CONVENTIONS.md#design-from-the-documentation-not-from-conjecture) (ADR-023)

### Change a project only from inside it

- A repository is changed only by work done in that repository. Work on another
  project that needs something from it opens an issue there — it does not edit
  files, commit, write or number an ADR, edit an existing ADR, or rebuild
  `dist/` there, however close the checkout is.
- A plan names such a dependency as an open issue, never as a phase of its own.
- A session delegated by another carries the same boundary. A measuring tool
  never changes what it measures: what the subject does not record is "not
  recorded".

Full details: [`CONVENTIONS.md` → Change a project only from inside it](CONVENTIONS.md#change-a-project-only-from-inside-it) (ADR-025)

### Commits must be small and typed

Format: `<type>: <short imperative description>`

Common types: `feat`, `fix`, `docs`, `chore`, `test`, `refactor`, `security`

---

## Project structure

This organization uses **series** as umbrella repositories, each managing individual
tool repositories as git submodules.

| Series | Umbrella repo |
|--------|---------------|
| chatops-series | nlink-jp/chatops-series |
| cli-series | nlink-jp/cli-series |
| cybersecurity-series | nlink-jp/cybersecurity-series |
| lab-series | nlink-jp/lab-series |
| lib-series | nlink-jp/lib-series |
| lite-series | nlink-jp/lite-series |
| skills-series | nlink-jp/skills-series |
| util-series | nlink-jp/util-series |
| archive-series | nlink-jp/archive-series — archived projects, read-only |

Each umbrella's `README.md` is the catalog: the single list of what a series
contains. It is not duplicated here. The table above once carried a `Tools`
column and it drifted — it named two projects that had moved series, four that
had been archived, and omitted two series entirely.

**After releasing a submodule project, always update the umbrella pointer** to
the published commit, without touching the submodule's working tree:

```sh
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

## Starting a new project

**Never jump straight to coding.** New projects must follow three phases:

1. **Plan** — Requirements first: problem statement, functional spec
   (commands/flags/I/O), design decisions, development plan with phases,
   required API scopes. Then the **design**, as three documents in the repo
   (`docs/en/` + `docs/ja/`): architecture (components, which carries each
   requirement, each one's contract, out of scope), detailed design (inputs,
   outputs, procedure, bounds, error and hostile-input handling, test
   design), development plan (Phase 1 is design; completion criteria per
   step). An independent pass checks the design against the requirements and
   the maintainer approves it before any code (ADR-029).
2. **Scaffold** — Create repo with correct structure (`main.go` at root,
   `Makefile` outputting to `dist/`, `.gitignore` with `dist/`). Run
   `check-org.sh` to verify. See CONVENTIONS.md for templates.
3. **Develop** — Write code following the design and the development policy
   below. A design change is made in the design documents and approved first;
   a review finding outside the design is a design change request, recorded as
   out of scope by default. Every independent pass is bounded before it
   starts: what against what, how many passes (default: one before release
   plus one over the fix diff), when to stop (ADR-029).

Full details and templates: [`CONVENTIONS.md` → Starting a New Project](CONVENTIONS.md#starting-a-new-project)

---

## Release checklist (summary)

**Pre-release gates (must pass before tagging):**

1. All tests pass (`make test` or `go test ./...` or `uv run pytest`)
2. README.md and README.ja.md are up to date with current features
3. CHANGELOG.md has an entry for this version
4. If inside a submodule: confirm you are on `main` branch (not detached HEAD)
5. `make vuln` passes on the release commit (release step 2)

**Release steps:**

The steps are [CONVENTIONS.md §Release Checklist](https://github.com/nlink-jp/.github/blob/main/CONVENTIONS.md#release-checklist) —
open it for each release. This is its outline, not a substitute.

1. Update `CHANGELOG.md` → commit `chore: release vX.Y.Z` (do not push yet)
2. `make vuln` (Go: `govulncheck`; Python: `uv audit --frozen`). A finding
   stops the release before the version is spent: `git reset --soft HEAD~1`,
   fix it in its own commit, commit the release again
3. Tag → push (the build reads its version from the tag)
4. `make clean && make package` — builds every platform, notarizes darwin/arm64
5. `make verify-release`
6. `gh release create` (no assets) — only after step 5 passes
7. Upload each archive one by one (`gh release upload`)
8. `make brew` for tap-eligible tools
9. Update umbrella submodule pointer
10. Update `nlink-jp/.github/profile/README.md` if new tool
11. Feed new knowledge back to `nlink-jp/knowledge` if any arose
12. Run `check-org.sh` to verify all green

---

## Communication language

Use **Japanese** when communicating with the user.
