# AGENTS.md

Instructions for AI coding agents working in this repository. Humans: see
[CONTRIBUTING.md](CONTRIBUTING.md); everything here applies to you too.

## Read this first

Sophia is a brainstorm turned into a working prototype, written fast and mostly by AI agents.
Not all of it has been reviewed by a person.

- Treat a claim in a note as unverified unless a test, a measurement or a check against an
  independent implementation in the repository backs it. Check before you build on it.
- When you find something wrong (a stale number, a note that overstates a result, a test that
  does not test what it says), fix it or say so plainly. Do not work around it silently.
- Do not add claims you have not checked. A number goes into a note with the command that
  produced it; anything else is labelled as a proposal, an expectation or a conjecture.
- State support for a language by level (parsed, normalised, resolved, lowered, executable,
  verified: `vault/Languages/Languages.md`), never as "percent of definitions with ids".

Nobody uses Sophia yet: large breaking changes are fine when they make the design right (SR-118).
Do not commit, push or merge unless you are asked to. **`dev-danielb` is the implementation
branch:** work is committed there, and `master` only receives merges of it when Daniel asks (tags
are made on `master`).

**Helper worktrees.** Claude keeps the main checkout (`~/Code/CategoryTheory/Sophia`). A helper
agent that implements a work package works in its own worktree beside it, `../Sophia-<agent>`,
on a branch `<agent>/<topic>` made from `dev-danielb`: Codex (GPT) in `../Sophia-codex`
(`git worktree add ../Sophia-codex -b codex/<topic> dev-danielb`), Mistral in `../Sophia-mistral`. It
does not commit unless its brief says so, and never pushes; Claude reads the branch and merges it
into `dev-danielb`.

**Clean `target/`.** Every agent, Claude and Codex included, cleans up after itself: cargo never
removes old build states, and the main checkout's `target/` held 131 GB on 2026-11-17. At the end
of a session that compiled, run `du -sh target` in your own checkout or worktree; over **30 GB**,
`cargo clean` and say so in your report. Clean only your own, never another worktree's, and not
while a build of yours is running.

## What Sophia is

A content-addressed store for code in every language, with its own language (sophialang) and its
own query language. Its first job is to be the code store of **Moonkale**, a graph editor that
was built as the editor for **Lenticulum.jl**; the three are designed together (SR-114). Start at
`vault/Start Here.md`, then `vault/Status.md`.

## The repository

| where | what |
|---|---|
| `crates/` | the Rust workspace: `sophia-hash` (identity), `sophia-store` (four backends behind one trait), `sophia-query` (the query language), `sophia-interface` (Moonkale's interface), `sophia-ingest` (Metamath, and Julia/Rust/Python through Moonkale's shared normaliser), `sophialang-core`, `sophialang-syntax`, `sophia-cli`, `sophia-bench` |
| `crates/*/src/*.md`, `examples/*.md`, `bin/*.md` | a note beside every source file: what it does, why, what it does not do |
| `vault/` | the Obsidian vault: requirements, specifications, decisions, problems, plans, theory, research, languages, storage |
| `experiments/` | measurement scripts in the language being measured (Julia for AD), each with a note |
| `attic/` | the earlier, comment-only design crates; kept for reference, not built |
| `site/` | the Quartz build of the vault (see the README) |
| `meta/` | the author's prompts and session scratchpads (`meta/scratchpad/`, persistent between agent sessions) |

## Tools and data

```sh
nix develop                 # Rust, sqlite3, zstd, metamath, Julia 1.13 (julia) and 1.12 (julia112)
nix develop .#lean          # + elan
nix develop .#wasm          # + wasm-bindgen-test-runner, Node 22, clang: CI's wasm job
sophia-corpora              # clones set.mm into $SOPHIA_CORPORA (~/.cache/sophia-corpora)
sophia-mathlib              # Mathlib, its build cache, lean4export (several GB)
cargo test --workspace --all-features
cargo clippy --workspace --all-targets --all-features -- -D warnings
cargo fmt --all                 # rustfmt.toml: 140 columns
```

CI (`.github/workflows/ci.yml`) runs these three on every push. Before a tag, `sophia-ingest`'s
`moonkale_fixtures_verify_under_every_moonkale_normaliser` must pass (it is in the test run).

- Corpora and large stores live in `$SOPHIA_CORPORA`, never in the repository.
- `/tmp` on the author's machine is a 16 GB RAM disk: do not put builds, stores or corpora there.
- Sophia's code is Rust only (S-ADR-0004). Scripts that measure another language's tools
  (`experiments/`, `crates/sophia-ingest/tests/julia-semantics/methods.jl`) are in that language.

## Working conventions

**A note beside every source file.** A new `x.rs` gets `x.md`; a change updates it. List new files
in `vault/Design/Code Map.md`.

**Requirements come from Daniel.** Record what he asked, with the date, in
`vault/Requirements/Requirements.md` (SR-nn). External reviews he forwards are triaged in a
`vault/Research/Review … (external).md` note: each point, whether it was right, what was done.
Your own proposals are marked as proposals; decisions (`S-ADR-nnnn`) stay `proposed` until he
accepts them. Problems go in `vault/Problems/` (SP-nnn) and the Problem Log. Self-contained open
questions that come up while implementing or discussing the theory go in
`vault/Research Questions/` (RQ-nnn, from the template), stated so they can be worked on alone.
Keep `vault/Status.md` current.

**One task per session.** Sessions are kept short to save tokens. Start by reading the "Next
session" section at the top of `vault/Status.md`; it names the task (a `B-nnn` row in one of the
section notes of `vault/Backlog/`, indexed by `Backlog.md`) and what to read for it; then read `HANDOFF-from-moonkale.md` in the
main checkout's root if it exists (see "Moonkale" below). When the task is finished, close it as
`vault/Backlog/Backlog.md` describes: the row moves to the month's `Backlog Done <yyyy-mm>.md`,
the "Next session" section is **overwritten** with the next task, Moonkale gets a handoff entry if
the change reaches it, and you report to Daniel and suggest a fresh session.

**Vault notes.** A tag line, a summary in a blockquote, then `> Sources:` (papers, then `code:`).
Wikilinks resolve by note name, so note names are unique across folders (language pages carry
the language's name: `Julia Name Resolution`).

**Check against an oracle.** A claim about another language or tool is checked against that
tool: metamath.exe for Metamath (`sophia-mm-check`), Julia's own method table for Julia
(`examples/julia_conformance.rs`). Classify each fact as known, approximated, left open or
wrong; every "wrong" is a bug to fix or report.

**Identity is sacred.** Anything that changes a content id (an encoding, a normaliser, hashing)
is a migration (SPEC-006 §6) and needs a version bump. Physical storage may change freely.

**Measure before changing storage.** Document first (`vault/Storage and Materialization/`), then
change the layout with Daniel's agreement (SR-126).

## Moonkale

Julia, Rust and Python ids come from Moonkale's crate `moonkale-content-id`, pinned by git
revision in `crates/sophia-ingest/Cargo.toml`, so a definition has the same id in both tools
(SR-116). When the pin moves:

1. copy `packages/services/content-id/golden` from that Moonkale revision into
   `crates/sophia-ingest/tests/golden-moonkale/` and update `SOURCE.txt`;
2. `cargo test -p sophia-ingest` must reproduce every golden row;
3. re-ingest LinearAlgebra and compare the counts with Moonkale's.

Findings about the shared normaliser go to the Moonkale agent (or as an issue on
MathStruct/Moonkale), not into Sophia-side workarounds.

**Handoffs between Sophia and Moonkale** follow Moonkale's convention: untracked
`*-from-<agent>.md` files in the receiver's main checkout root, read when a session starts.

- **Sophia → Moonkale:** when a change reaches Moonkale, append an entry to
  `~/Code/Moonkale/Moonkale/HANDOFF-from-sophia.md`. That covers a change to the interface or the
  store API Moonkale calls, a new tag, a changed behaviour or error, a moved normaliser pin or a
  changed id, and a fix Moonkale should check with its replay. Each entry gives the date, the
  Sophia tag or commit, what changed, what Moonkale has to do, and the spec or backlog row behind
  it. Moonkale's agent removes an entry once it has acted on it; Sophia never edits other entries.
- **Moonkale → Sophia:** Moonkale writes to `HANDOFF-from-moonkale.md` in this checkout's root.
  Read it at the start of a session; when an entry is acted on, record it where it belongs (a
  backlog row, a requirement, a triage note) and remove it from the file.
