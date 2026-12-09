# Recent Updates & Decisions

This file is the append-only log of project decisions and notable changes, maintained by coding agents following the `recent-updates` skill. Everything below the marker line is user-owned history: slopctl never overwrites it during init or merge.

<!-- {changelog} -->

### 2026-12-09 (v0.4.0, license file)

- added `LICENSE` with the standard mit text; the copyright line names the author without a year
- the readme license section links to it
- rationale: user request; github detects the license from the file
- version bump: none, no code change

### 2026-12-09 (v0.4.0, shell completions)

- added `sysq completions [zsh|bash|fish]`, which prints argumentparser's completion script; without an argument it uses the shell from `$SHELL`
- the shell argument is optional because a required positional is checked before `validate()`, which would break the hidden `sysq completions --help`
- `sysq dump --group` completes the ioreport group names of this mac, read live; candidates are escaped per shell (zsh colons, bash spaces)
- verified in real shells: zsh via an interactive session driven by expect, bash by sourcing the script; fish not installed, unverified
- documented installation in the readme
- rationale: user request; easier than the hidden `--generate-completion-script`
- version bump: 0.3.1 to 0.4.0 (MINOR - new subcommand; includes the uncommitted 0.3.1 help-page fix)

### 2026-12-09 (v0.3.1, help pages)

- `--version` and `-h, --help` are listed only on the root help page, no longer on every subcommand page
- subcommands turn off argumentparser's built-in help names and use a hidden `SubcommandHelp` flag, so `sysq <subcommand> --help` and `sysq help <subcommand>` still work
- `--version` is a root flag instead of `CommandConfiguration.version`, which argumentparser lists on every subcommand page and cannot hide
- rationale: user request; subcommand pages show only their own options
- version bump: 0.3.0 to 0.3.1 (PATCH - help output change, no new behaviour)

### 2026-12-09 (v0.3.0, 09:15, load command)

- renamed `sysq ane-load` to `sysq load`, which takes `--cpu`, `--gpu`, `--ane` like `monitor` and `calibrate` (default all three)
- the selected loads run at the same time, each in its own task, and report work units per second
- rationale: user request; the cpu and gpu load generators from calibration are now usable for checking `monitor` by hand
- version bump: none, part of the not yet committed 0.3.0 change

### 2026-12-09 (v0.3.0, 09:00, cpu and gpu metrics)

- `monitor` measures cpu, gpu and ane, selected with `--cpu`, `--gpu`, `--ane` (default all three); `calibrate` takes the same flags
- cpu: utilization = mean busy residency of the per-core `CPU Core Performance States` channels (idle = DOWN, IDLE), in total and per E/P cluster; power from `CPU Energy` and the `<x>ACC<n>_CPU` cluster channels
- gpu: utilization from `GPUPH` residency outside the `OFF` floor; power from `GPU Energy` (nJ)
- calibration covers all three processors with a `LoadGenerator` each (simd on all cores, metal kernel, vision) and stores cpu cluster peaks too; first run with all three takes about 30 s
- replaced the ane-only types with `Processor`, `ProcessorSampler`, `ProcessorReading`, `ProcessorReport`, `ProcessorCalibration` and `PowerCalibrator`; shared arithmetic moved to `ChannelMath`
- report json schema 2 (`cpu`, `gpu`, `ane` objects, unselected omitted); calibration file schema 2 (entries per processor), older files are ignored and recalibrated
- text output is one compact line with peak values; averages are in the json
- added `Docs/CPU Load Counters.md` and `Docs/GPU Load Counters.md`
- rationale: user request; cluster detail and per-processor calibration as chosen by the user; core residency keeps one ioreport subscription for all metrics
- measured on m3 max: cpu 23.8 W (E 1.6 W, P 22.2 W), gpu 21.4 W, ane 2.22 W peak
- version bump: none, part of the not yet committed 0.3.0 change

### 2026-12-09 (v0.3.0, 08:45, failed calibration is not repeated)

- a failed first-run calibration is now stored as an entry with a null peak, and later runs don't calibrate again; only `sysq calibrate` retries
- replaces the earlier retry-on-every-run behaviour from the per-chip calibration entry below
- `CalibrationStore.calibration(for:)` returns the whole entry so "never calibrated" and "calibrated, power unavailable" stay distinct
- rationale: user decision; the 10 s calibration should not run on every start of a Mac whose ane power can't be measured
- version bump: none, part of the not yet committed 0.3.0 change

### 2026-12-09 (v0.3.0, per-chip ane power calibration)

- the first `monitor` run on a chip loads the neural engine for 10 s and stores the peak ane power in `~/Library/Application Support/sysq/calibration.json`, keyed by chip name
- `monitor` raises the stored peak whenever it measures more and shows power as % of peak (`powerPercentOfPeak` in json)
- a failed calibration stores nothing and is retried on the next run; live readings never create an entry, so an idle reading can't become the peak
- added `sysq calibrate` to measure again and replace the stored peak
- progress and warnings go to standard error so `--json` output stays clean
- extracted the sampling loop into `ChannelPoller`, shared by `monitor` and calibration
- rationale: implements design rule 4 from the ane notes (no hardcoded maximum, seed per chip, raise on higher values)
- measured on m3 max: 2.23 W peak with the vision load
- version bump: 0.2.0 to 0.3.0 (MINOR - new feature and subcommand)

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
