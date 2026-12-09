# Recent Updates & Decisions

This file is the append-only log of project decisions and notable changes, maintained by coding agents following the `recent-updates` skill. Everything below the marker line is user-owned history: slopctl never overwrites it during init or merge.

<!-- {changelog} -->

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
