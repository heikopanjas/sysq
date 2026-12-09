# Project Instructions for AI Coding Agents

**Last updated:** 2026-12-09

<!-- {preamble} -->

# ⚠️ Before You Start

Run `/init-session` at the beginning of each new session, OR read this entire file before proceeding.

**DO NOT** make code changes or commits until you have done one of the above.

<!-- {mission} -->

## Mission Statement

sysq is a macOS command-line tool that samples performance counters on the local Mac, or on a remote Mac over SSH. The first metric is Apple Neural Engine (ANE) load; CPU and GPU follow. Background and design rules for the ANE metric are in `Docs/What High ANE Load Looks Like.md`.

Key features:

- ANE load from PMP residency in IOReport (the only source on macOS 27), cross-checked against Energy Model watts on macOS 15 and 26
- Samples every 250 ms and reports both the peak and the average for each 1-second interval, so short ANE bursts stay visible
- Reports a metric as unavailable when its counter is missing, instead of printing 0
- Plain-text output for people, `--json` output for scripts
- Remote mode runs `sysq --json` on the remote Mac through the user's own `ssh` and parses the result: no daemon, no open ports

## Technology Stack

- **Language:** Swift 6 language mode (strict concurrency), Swift 6.4 toolchain
- **Framework:** swift-argument-parser for the CLI; IOReport (private, `libIOReport.dylib`) and IOKit for counters
- **Platform:** macOS 15 or later, Apple silicon only
- **Version Control:** Git
- **Package Manager:** Swift Package Manager
- **License:** MIT

## Session Protocol

When starting a new session, read this entire file and confirm you have
understood the project instructions before proceeding. Summarize the project
purpose and key conventions briefly. Do not make changes until you have
confirmed your understanding.

<!-- {principles} -->

## Primary Instructions

- Avoid making assumptions. If you need additional context to accurately answer the user, ask the user for the missing information. Be specific about which context you need.
- Always provide the name of the file in your response so the user knows where the code goes.
- Always break code up into modules and components so that it can be easily reused across the project.
- All code you write MUST be fully optimized. ‘Fully optimized’ includes maximizing algorithmic big-O efficiency for memory and runtime, following proper style conventions for the code, language (e.g. maximizing code reuse (DRY)), and no extra code beyond what is absolutely necessary to solve the problem the user provides (i.e. no technical debt). If the code is not fully optimized, you will be fined $100.

### Working Together

This file (`AGENTS.md`) is the primary instructions file for AI coding assistants working on this project. Agent-specific instruction files (such as `CLAUDE.md`, `.github/copilot-instructions.md`, `.cursorrules`) reference this document, maintaining a single source of truth.

When initializing a session or analyzing the workspace, refer to instruction files in this order:

1. `AGENTS.md` (this file - primary instructions and single source of truth)
2. Agent-specific reference file (if present - points back to AGENTS.md)

### Update Protocol (CRITICAL)

**PROACTIVELY update this file (`AGENTS.md`) as we work together.** Whenever you make a decision, choose a technology, establish a convention, or define a standard, you MUST update AGENTS.md immediately in the same response.

**Update ONLY this file (`AGENTS.md`)** when coding standards, conventions, or project decisions evolve. Do not modify agent-specific reference files unless the reference mechanism itself needs changes.

**When to update** (do this automatically, without being asked):

- Technology choices (build tools, languages, frameworks)
- Directory structure decisions
- Coding conventions and style guidelines
- Architecture decisions
- Naming conventions
- Build/test/deployment procedures

**How to update AGENTS.md:**

- Maintain the "Last updated" timestamp at the top
- Add content to the relevant section (Project Overview, Coding Standards, etc.)
- Log every change in the "Recent Updates & Decisions" log in `UPDATES.md` with:
  - Date (with time if multiple updates per day)
  - Brief description
  - Reasoning for the change
- New log entries go directly below the changelog marker in `UPDATES.md`, newest first; load the `recent-updates` skill for the full rules
- Preserve the AGENTS.md structure: title header → timestamp → main instructions

## Best Practices

### When Updating This Repository

1. **Maintain Consistency**: Keep code style consistent across the codebase
2. **Test First**: Write tests before implementing features when applicable
3. **Document Changes**: Update documentation when changing functionality
4. **Code Review**: Run `/code-review` (or the Swift Code Reviewer agent) on the diff before proposing a commit. The user reviews and approves every commit.
5. **Date Changes**: Update the "Last updated" timestamp in this file when making changes
6. **Log Updates**: Add entries to the "Recent Updates & Decisions" log in `UPDATES.md`

### Development Guidelines

- **Package layout:**
  - `Sources/sysq`: executable target; argument parsing and output only
  - `Sources/SysqCore`: library target; samplers, metric models, formatting, remote client
  - `Sources/CIOReport`: C module (module map and header) that declares the IOReport functions; link with `-lIOReport`
  - `Tests/SysqCoreTests`: tests for `SysqCore`
- **One sampler per metric.** Each metric (ANE now, CPU and GPU later) is one type conforming to a shared sampler protocol in `SysqCore`, so a new metric does not touch the CLI target.
- **Keep private API contained.** IOReport calls live only in `SysqCore`, behind the sampler protocol. The executable target never imports `CIOReport`.
- **Match IOReport channels by prefix.** Look in the `PMP`, `PMP0` and `PMP1` groups and match ANE channels by name prefix, never by fixed index or full name; channel names differ per chip (see the table in the ANE doc).
- **Unavailable is not zero.** A missing channel produces an unavailable value, distinct from a measured 0.
- **No hardcoded maxima.** Seed the watt scale per chip and raise it whenever a higher value is measured.
- **Diagnostic tools are separate targets.** The IOReport channel dump and the Core ML load generator described in the ANE doc are their own executable targets, not `sysq` subcommands.
- **Formatting:** run `swift-format` with the repository's `.swift-format` before proposing a commit.

### Security & Safety

- Never include API keys, tokens, or credentials in code
- Always require explicit human confirmation before commits
- Maintain conventional commit message standards
- Keep change history transparent through commit messages
- Remote mode uses the user's existing SSH setup (keys, `~/.ssh/config`). sysq never stores or prompts for passwords and never opens a listening port
- Launch `ssh` with `Process` and an argument array, never through a shell string; reject host arguments that start with `-` to prevent option injection
- Treat JSON from a remote host as untrusted: decode it with `Codable` into fixed types and reject unknown schema versions
- sysq runs without root; do not add `sudo` code paths (root does not unlock the gated macOS 27 counters)

### Testing

Logic is tested against recorded IOReport data; live hardware is only needed to record that data and to check the final numbers.

- Unit tests: `Tests/SysqCoreTests`, one file per source type named `<Type>Tests.swift`. Cover channel-name matching, the residency formula, peak/average bucketing, the unavailable case and JSON round-trips, using IOReport fixtures captured with the dump tool
- Integration tests: tests that read live IOReport carry a `.hardware` tag and are run by hand, together with the Core ML load generator. Remote mode is checked by hand against `ssh localhost`
- Test coverage requirements: no percentage target; every parser and formula has tests, including the unavailable case
- Testing framework: Swift Testing (`import Testing`); load the `swift-testing-pro` skill before writing tests

### Documentation

- Code comments: `///` doc comments on every public `SysqCore` declaration. Inline comments explain why, for example a chip-specific channel quirk, with a pointer to the source in `Docs/`
- API documentation: DocC-compatible `///` comments in the source; no generated documentation site for now
- README updates: create `README.md` with the first runnable version; update it whenever a command, flag or output field changes
- Research notes: counter research goes in `Docs/`, one file per metric, with links to its sources
- Changelog: maintained in `UPDATES.md` (see the `recent-updates` skill)

<!-- {languages} -->

## Swift Coding Standards

Load the `swift-coding-conventions` skill before writing, reviewing, or refactoring Swift code.
Load the `swift-build-commands` skill when building or running the project.

<!-- {integration} -->

## Commit Protocol

- **NEVER commit automatically** — always wait for explicit user confirmation
- Stage changes, write a conventional commits message (max 50-char subject, 72-char body lines), then commit
- Load the `git-workflow` skill for the full message format, character limits, and examples before committing
- Never add co-authorship trailers or any attribution naming an AI coding agent to commit messages

## Recent Updates & Decisions

Project decisions and notable changes are logged in `UPDATES.md`, below its changelog marker. The log is append-only: add new entries at the top, never edit or delete existing ones, and keep the "Last updated" timestamp in `AGENTS.md` in sync. Load the `recent-updates` skill for the entry format and full rules.

## Semantic Versioning

Automatically bump the project version after every code change and include it in the same commit. Load the `semantic-versioning` skill for the full PATCH/MINOR/MAJOR decision rules.
