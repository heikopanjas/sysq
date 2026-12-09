# Project Instructions for AI Coding Agents

**Last updated:** 2026-12-09

<!-- {preamble} -->

# ⚠️ Before You Start

Run `/init-session` at the beginning of each new session, OR read this entire file before proceeding.

**DO NOT** make code changes or commits until you have done one of the above.

<!-- {mission} -->

## Mission Statement

sysq is a macOS command-line tool that samples performance counters on the local Mac, or on a remote Mac over SSH. It measures utilization and power of the CPU (total and per E/P cluster), the GPU and the Apple Neural Engine (ANE), selected with `--cpu`, `--gpu` and `--ane` (default: all three). Background and design rules are in `Docs/` (`What High ANE Load Looks Like.md`, `CPU Load Counters.md`, `GPU Load Counters.md`).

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
  - `Sources/sysq`: the only executable target; argument parsing and output only. One file per subcommand: `monitor` (default), `calibrate`, `load`, `dump`
  - `Sources/SysqCore`: library target; IOReport wrapper, samplers, metric models, formatting, ANE load generator, remote client
  - `Sources/CIOReport`: C module (module map and header) that declares the IOReport functions; link with `-lIOReport`
  - `Tests/SysqTests`: tests for both `SysqCore` and `sysq`, in `Core/`, `Commands/`, `Support/` (fakes, helpers) and `Fixtures/`
  - `Scripts/coverage.sh`: the coverage gate
- **One sampler per processor.** `CPUSampler`, `GPUSampler` and `ANESampler` conform to `ProcessorSampler` and return a `ProcessorReading` (utilization, power, clusters). `Processor` (`cpu`, `gpu`, `ane`) maps to its sampler and its calibration load generator. Shared channel arithmetic (energy to watts, busy residency, de-duplication) lives in `ChannelMath`.
- **Keep private API contained.** IOReport calls live only in `SysqCore`. The executable target never imports `CIOReport`.
- **Match IOReport channels by prefix.** Look in the `PMP`, `PMP0` and `PMP1` groups and match ANE channels by name prefix, never by fixed index or full name; channel names differ per chip (see the table in the ANE doc).
- **Unavailable is not zero.** A missing channel produces an unavailable value, distinct from a measured 0.
- **No hardcoded maxima.** Seed the watt scale per chip and raise it whenever a higher value is measured.
- **Single executable.** sysq ships one binary. Helpers (`sysq calibrate`, `sysq load`, `sysq dump`) are subcommands; their logic lives in `SysqCore`. `monitor`, `calibrate` and `load` share the `--cpu`, `--gpu`, `--ane` selection (`ProcessorSelection`; none given selects all three).
- **IOReport and Vision boundaries.** All IOReport calls go through the `IOReportAPI` protocol and all Vision calls through `ImageClassifier`. The live implementations (`LiveIOReport`, `VisionImageClassifier`) only forward calls and contain no branches; every decision lives in the code that uses them, so fakes can drive it. `IOReportSubscription` converts each channel into a plain `ChannelSample` value, and all metric logic works on those values.
- **Command environment.** Subcommands get IOReport, the image classifier, the sample interval and output from `CommandEnvironment.current` (a task local). Tests replace it with fakes; command code never touches `FileHandle`, IOReport or Vision directly.
- **No default argument values** in `Sources/`: llvm-cov counts each as a separate function, which breaks the coverage gate when the default is unused.
- **Output format.** Text by default: one line per report with each selected processor's peak values, `n/a` for unavailable ones. `--json` prints one `Report` per line (newline-delimited JSON, unbuffered) with a `schemaVersion` field (currently 2) and peak and average for every value. Unavailable values are encoded as `null`, never omitted; processors that were not selected are omitted.
- **Version.** The version lives only in `Sources/SysqCore/Version.swift` (`sysqVersion`).
- **Help pages.** Only the root help page (`sysq --help`) lists `--version` and `-h, --help`. Every subcommand sets `helpNames: []`, adds `@OptionGroup var help: SubcommandHelp` and calls `try self.help.check(self)` first in `validate()`, which keeps `sysq <subcommand> --help` working without listing it. `--version` is a flag on the root command, not `CommandConfiguration.version`, which ArgumentParser would list on every subcommand page.
- **Calibration.** Peak power per processor (and per CPU cluster) lives in `~/Library/Application Support/sysq/calibration.json`, keyed by the chip name from `machdep.cpu.brand_string` (for example `Apple M3 Max`) and then by processor, with a `schemaVersion`. `monitor` calibrates each selected processor without an entry on its first run (10 s of full load each via its `LoadGenerator`: SIMD on all CPU cores, a Metal kernel on the GPU, Vision on the ANE), raises stored peaks whenever it measures more, and never creates a peak from live readings alone. A failed first-run calibration is stored as an entry with a `null` peak, which stops automatic calibration of that processor on that chip; only `sysq calibrate` retries. `sysq calibrate` replaces an entry when it succeeds and leaves it unchanged when it fails (and exits non-zero).
- **Shell completions.** `sysq completions [zsh|bash|fish]` prints ArgumentParser's completion script (default: the shell in `$SHELL`). Options whose values depend on this Mac use `completion: .custom`; the closure calls a testable static function that reads `CommandEnvironment.current` and escapes candidates per shell (`Dump.groupCompletions`: `:` as `\:` for zsh's `_describe`, spaces double-escaped for bash's `compgen -W`, fish unescaped).
- **Failable system calls.** Wrap them with `unwrap(_:or:)` (in `SysqCore`) so adapters such as `GPULoadGenerator` have no branches the tests can't reach.
- **Standard error for progress.** Progress and warnings go through `CommandEnvironment.writeError` to standard error; standard output carries only the command's result.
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

- Unit tests: `Tests/SysqTests/Core` and `Tests/SysqTests/Commands`, one file per source type named `<Type>Tests.swift`. Cover channel-name matching, the residency formula, peak/average bucketing, the unavailable case and JSON round-trips, using IOReport fixtures captured with `sysq dump --json`
- Fixtures: `Tests/SysqTests/Fixtures/<chip>-<os>-<state>.json`, for example `m3max-macos15-load.json`; record idle and load as a pair
- Fakes: `FakeIOReport` and `FakeImageClassifier` in `Tests/SysqTests/Support/` drive every branch, including failures real hardware never produces. The live adapters are covered by calling them once on groups every Apple silicon Mac has (`Energy Model`, `CPU Stats`) and on Vision's CPU path; those tests need no ANE activity
- Hardware tests: tests that assert on real ANE counters carry the `.hardware` tag, run only with `SYSQ_HARDWARE_TESTS=1`, and are not part of the coverage gate. Check the metrics under load by hand with `sysq load` (selected loads run at the same time) while `sysq` runs in another terminal. Remote mode is checked by hand against `ssh localhost`
- Test coverage requirements (quality gate): **100 % of lines, functions, regions and branches** in `SysqCore` and `sysq`, measured by `Scripts/coverage.sh` on Apple silicon without the hardware tests. The script exits non-zero below 100 %. **The tool is not finished, and nothing is committed, until the gate passes.** llvm-cov reports no branch data for Swift, so the branch check currently passes with 0 of 0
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
- Run `Scripts/coverage.sh` first; do not commit if it fails
- Stage changes, write a conventional commits message (max 50-char subject, 72-char body lines), then commit
- Load the `git-workflow` skill for the full message format, character limits, and examples before committing
- Never add co-authorship trailers or any attribution naming an AI coding agent to commit messages

## Recent Updates & Decisions

Project decisions and notable changes are logged in `UPDATES.md`, below its changelog marker. The log is append-only: add new entries at the top, never edit or delete existing ones, and keep the "Last updated" timestamp in `AGENTS.md` in sync. Load the `recent-updates` skill for the entry format and full rules.

## Semantic Versioning

Automatically bump the project version after every code change and include it in the same commit. Load the `semantic-versioning` skill for the full PATCH/MINOR/MAJOR decision rules.
