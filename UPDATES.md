# Recent Updates & Decisions

This file is the append-only log of project decisions and notable changes, maintained by coding agents following the `recent-updates` skill. Everything below the marker line is user-owned history: slopctl never overwrites it during init or merge.

<!-- {changelog} -->

### 2026-12-09 (v0.2.0, 08:15, 100 % coverage gate)

- added a quality gate: 100 % of lines, functions, regions and branches in `SysqCore` and `sysq`; the tool is not finished below that
- `Scripts/coverage.sh` runs the tests without the hardware suite and exits non-zero below 100 %; required before every commit
- ioreport and vision calls go through the `IOReportAPI` and `ImageClassifier` protocols with branch-free live adapters, so fakes cover every branch including failures
- subcommands read their dependencies from a task-local `CommandEnvironment`, so command tests run with fakes and capture output
- merged the tests into one `SysqTests` target linking both modules, so the fakes are shared
- load generator now classifies a `CIImage`, which removes the unreachable image-creation failure path
- rationale: the user wants the gate independent of ane activity and the opt-in hardware tests
- version bump: none, part of the not yet committed 0.2.0 change

### 2026-12-09 (v0.2.0, 08:00, local ane load monitor)

- added the swift package: `CIOReport` system library, `SysqCore` library, single `sysq` executable, `SysqCoreTests`
- `sysq` (default `monitor`) samples every 250 ms and prints peak and average per second as text or one json object per line
- ane utilization = 1 - floor-state residency / total over pmp ane channels; power = energy model ane energy / interval
- added `--strategy max|af-bw|average` for combining ane channels; default max
- diagnostics are subcommands (`sysq dump`, `sysq ane-load`) instead of separate tools, so sysq ships one binary
- `sysq ane-load` uses vision image classification pinned to the neural engine, no model file
- rationale: m3 max on macos 15.8 uses group pmp0 and different channel names than the notes, and only some channels move under load; dumps recorded as test fixtures
- dropped the planned interval aggregator type; `MetricValue(samples:)` does the aggregation
- version bump: 0.1.1 to 0.2.0 (MINOR - first feature)

### 2026-12-09 (v0.1.1, project definition)

- filled in the AGENTS.md placeholders: mission, technology stack, package layout, development, security, testing and documentation guidelines
- sysq is a macOS command-line tool for local and remote performance counters; ane load is the first metric, per `Docs/What High ANE Load Looks Like.md`
- chose swift 6 with swiftpm, swift-argument-parser, swift testing, macos 15 minimum on apple silicon, mit license
- remote mode runs `sysq --json` over the user's ssh instead of a daemon
- rationale: ssh reuses existing authentication and opens no ports; macos 15 covers both the energy model path (15/26) and the pmp residency path (27)
- version bump: 0.1.0 to 0.1.1 (PATCH - documentation only)

### 2025-10-05 (v0.1.0, initial setup)

- initial AGENTS.md setup
- established core coding standards and conventions
- defined repository structure and governance principles
