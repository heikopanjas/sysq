# sysq

sysq samples performance counters on a Mac and prints them once per second. The first metric is Apple Neural Engine (ANE) load: utilization from IOReport PMP residency and power from the IOReport Energy Model. Remote monitoring over SSH and CPU/GPU metrics are planned.

Requires macOS 15 or later on Apple silicon. No root needed.

## Build

```bash
swift build -c release
.build/release/sysq --help
```

## Usage

```bash
sysq                     # one line per second until Ctrl-C
sysq --count 10          # stop after 10 lines
sysq --json              # one JSON object per line
sysq --strategy af-bw    # how ANE channels are combined: max (default), af-bw, average
```

Each line shows the peak and the average of four 250 ms samples, so short ANE bursts stay visible:

```text
7:54:04  ANE  util 72.8 % (avg 72.2 %)  power 2.15 W (avg 2.13 W)
```

A metric whose counter is missing on this Mac shows as `unavailable` (`null` in JSON), not as 0.

JSON lines look like this; `schemaVersion` changes when the shape changes incompatibly:

```json
{"ane":{"powerWatts":{"average":2.13,"peak":2.15},"utilizationPercent":{"average":72.2,"peak":72.8}},"schemaVersion":1,"timestamp":"2026-12-09T06:54:04Z"}
```

## Diagnostics

```bash
sysq dump --group PMP0 --group "Energy Model"   # every channel's change over 1 s
sysq dump --group PMP0 --json > channels.json   # same, as JSON (the test fixture format)
sysq ane-load --seconds 30                      # sustained ANE load via Vision
```

Run `sysq ane-load` in one terminal and `sysq` in another to see the ANE metric respond.

## Tests

```bash
swift test                              # all tests; IOReport and Vision logic runs against fakes
Scripts/coverage.sh                     # coverage gate: fails below 100 % lines, functions, regions, branches
SYSQ_HARDWARE_TESTS=1 swift test        # also check the real ANE counters (not part of the gate)
```

The tests need an Apple silicon Mac but no ANE activity.

Background on the ANE counters: [Docs/What High ANE Load Looks Like.md](Docs/What%20High%20ANE%20Load%20Looks%20Like.md).

## License

MIT
