# sysq

sysq samples performance counters on a Mac and prints them once per second: utilization and power of the CPU (in total and per efficiency/performance cluster), the GPU and the Apple Neural Engine (ANE), read from IOReport. Remote monitoring over SSH is planned.

Requires macOS 15 or later on Apple silicon. No root needed.

## Build

```bash
swift build -c release
.build/release/sysq --help
```

## Usage

```bash
sysq                     # CPU, GPU and ANE, one line per second until Ctrl-C
sysq --cpu --ane         # only the selected processors (--cpu, --gpu, --ane; default: all three)
sysq --count 10          # stop after 10 lines
sysq --json              # one JSON object per line
sysq --strategy af-bw    # how ANE channels are combined: max (default), af-bw, average
```

Each line shows, per processor, utilization and power as the peak of four 250 ms samples (so short bursts stay visible), the power relative to this chip's calibrated peak, and for the CPU the efficiency (E) and performance (P) clusters:

```text
8:43:53  CPU 8.2 % 2.90 W (12 % of peak) [E 13.0 % 0.11 W, P 6.7 % 2.79 W]  GPU 12.6 % 0.07 W (0 % of peak)  ANE 75.0 % 2.20 W (99 % of peak)
```

A value whose counter is missing on this Mac shows as `n/a` (`null` in JSON), not as 0.

JSON lines carry peak and average for every value; processors that were not selected are left out, and `schemaVersion` changes when the shape changes incompatibly (shortened):

```json
{"ane":{"clusters":{},"powerPercentOfPeak":{"average":99.1,"peak":100},"powerWatts":{"average":2.21,"peak":2.23},"utilizationPercent":{"average":74.6,"peak":75}},"cpu":{"clusters":{"E":{...},"P":{...}},...},"gpu":{...},"schemaVersion":2,"timestamp":"2026-12-09T07:43:53Z"}
```

## Calibration

The first time `sysq` runs on a chip, it calibrates each selected processor that has no calibration yet: it runs a full load for 10 seconds (SIMD math on all CPU cores, a Metal compute kernel on the GPU, Vision image classification on the ANE) and records the highest power it measures, for the CPU also per cluster. With all three selected, the first run takes about 30 seconds. The peaks are stored per chip in `~/Library/Application Support/sysq/calibration.json` and raised whenever `sysq` later measures more. Progress and warnings go to standard error, so `--json` output stays clean.

If a processor's power can't be measured (for example where macOS gates the Energy Model counters), sysq records that for the chip and shows that power without `% of peak`. It does not calibrate that processor automatically again; run `sysq calibrate` to retry.

```bash
sysq calibrate          # measure CPU, GPU and ANE again and replace the stored peaks
sysq calibrate --gpu    # only the GPU
```

## Shell completions

sysq completes its subcommands, flags and option values in zsh, bash and fish, including the IOReport group names of this Mac for `sysq dump --group`. `sysq completions` prints the script for your login shell; name the shell to pick another one. Save it where your shell loads completions, then start a new shell:

```bash
# zsh: add fpath=(~/.zfunc $fpath) before compinit in ~/.zshrc
mkdir -p ~/.zfunc && sysq completions zsh > ~/.zfunc/_sysq

# bash (Homebrew bash-completion)
sysq completions bash > "$(brew --prefix)/etc/bash_completion.d/sysq"

# fish
sysq completions fish > ~/.config/fish/completions/sysq.fish
```

Group names contain spaces (`Energy Model`); zsh and fish quote them for you, bash inserts them escaped (`Energy\ Model`). In bash, complete from the start of the name: once you have typed past an escaped space, bash offers nothing.

## Diagnostics

```bash
sysq dump --group PMP0 --group "Energy Model"   # every channel's change over 1 s
sysq dump --group PMP0 --json > channels.json   # same, as JSON (the test fixture format)
sysq load --seconds 30                          # CPU, GPU and ANE load at once (the calibration loads)
sysq load --gpu --ane                           # only the selected processors
```

Run `sysq load` in one terminal and `sysq` in another to see the metrics respond.

## Tests

```bash
swift test                              # all tests; IOReport and Vision logic runs against fakes
Scripts/coverage.sh                     # coverage gate: fails below 100 % lines, functions, regions, branches
SYSQ_HARDWARE_TESTS=1 swift test        # also check the real ANE counters (not part of the gate)
```

The tests need an Apple silicon Mac but no ANE activity.

Background on the counters: [ANE](Docs/What%20High%20ANE%20Load%20Looks%20Like.md), [CPU](Docs/CPU%20Load%20Counters.md), [GPU](Docs/GPU%20Load%20Counters.md).

## License

MIT, see [LICENSE](LICENSE).
