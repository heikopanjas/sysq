# What High ANE Load Looks Like

Dec 7, 2026 · @Heiko Panjas

Notes for the CPU/GPU/ANE menu bar monitor. The Apple Neural Engine is either fully on or fully off, and its load comes in bursts. There is no utilization counter. Up to macOS 26, load can be inferred from ANE power in the IOReport Energy Model. On macOS 27 that counter is gated, and load has to come from ANE residency in the PMP group.

## Idle: exactly 0 W

The ANE is power-gated, not just clock-gated. When no job is running, its rail is off, so the reading is a hard 0 mW rather than a small idle floor ([ANE guide: Power and efficiency](https://ane-guide.readthedocs.io/en/latest/part-3-performance/10-power-efficiency.html)). For most of the day the graph will be a flat zero, with none of the background noise the CPU shows.

## Light, everyday load: short spikes

System features such as Visual Look Up, Photos analysis, Live Text and camera effects run the ANE for a fraction of a second at a time.

- In Howard Oakley's measurements of a single Visual Look Up, the log showed several separate ANE bursts of about 0.1–0.25 s each ([Eclectic Light: How much power does Visual Look Up use?](https://eclecticlight.co/2025/09/02/how-much-power-does-visual-look-up-use/)).
- Very small models produce even less. One experiment sampling every 500 ms caught isolated readings of around 29–37 mW between long runs of zeros ([experiments-coreml-ane-distilbert](https://github.com/anentropic/experiments-coreml-ane-distilbert)).

A 1-second average smooths most of these spikes away.

## Sustained heavy load: a few watts, more on big chips

Running a Core ML model in a loop (Stable Diffusion, Whisper, image upscaling) holds ANE power at a steady level. Reference points:

| Workload | Chip | ANE power |
| --- | --- | --- |
| Pixelmator Pro super-resolution, observed in asitop | M1 | over 5 W |
| Minimal matrix multiply (dispatch floor) | M1 Max | \~0.9 W |
| Compute-bound 1024×4096 fp16 matrix multiply | M1 Max | \~4.3 W |
| Same matrix multiply in int8 | M1 Max | \~5.8 W |
| Reported in an asitop bug report | not stated | 16.1 W |

Power rises with how hard the ANE is working, so watts are a usable stand-in for load. The 16.1 W report shows up in asitop as "200% ANE usage", because asitop divides by a hardcoded maximum of 8 W ([asitop issue #57](https://www.github.com/tlkh/asitop/issues/57)).

Sources for the table: [Apple Developer Forums](https://origin-devforums.apple.com/forums/profile/WJOHNAS/comments), [ANE guide](https://ane-guide.readthedocs.io/en/latest/part-3-performance/10-power-efficiency.html), [asitop #57](https://www.github.com/tlkh/asitop/issues/57).

## macOS 27: ANE power is gated, residency still works

On macOS 27 the IOReport Energy Model counters for CPU, DRAM and ANE stop updating for ordinary processes; only GPU Energy keeps counting. The kernel refreshes them only for a process holding the private entitlement `com.apple.private.pmgr.nrg.reporting` ([macpow](https://github.com/k06a/macpow)). Running with sudo does not help: `powermetrics` gets access through the entitlement, not through root ([macmon](https://github.com/vladkens/macmon)).

The counters are gated rather than dead: they advance only while an entitled sampler such as Activity Monitor or powermetrics runs. No other IOReport group or SMC key carries ANE energy, so ANE watts are not available ([mactop PR #98](https://github.com/metaspartan/mactop/pull/98)).

[mactop](https://github.com/metaspartan/mactop) falls back in this order:

1. **ANE residency in the PMP group**, giving a live utilization percentage ([PR #98](https://github.com/metaspartan/mactop/pull/98)).
2. **The IORegistry power-domain duty value for `H11ANEIn`**, when IOReport comes back empty ([PR #75](https://github.com/metaspartan/mactop/pull/75)).
3. **Binary on/idle** for exclave power domains, where no percentage is available ([PR #75](https://github.com/metaspartan/mactop/pull/75)).

The PMP channel names differ by chip:

| Chip | IOReport group | AF bandwidth channel | DCS bandwidth channel |
| --- | --- | --- | --- |
| M1–M4 | `PMP` | `ANE-AF-BW` | `ANE-DCS-BW` |
| M5 Max | `PMP0` | `ANE-LNK<m>-AF-BW` | `ANE-DCS-BW` |
| M5 Ultra | `PMP0`, `PMP1` | `ANE<n>-LNK<m>-AF-BW` | `ANE<n>-DCS-BW` |

On M5 Max and Ultra the bare `PMP` group has no channels. On M5 Ultra only the `LNK` channels record residency. mactop's PR does not state the formula.

### Measured on M3 Max, macOS 15.8 (Dec 9, 2026)

`sysq dump` at idle and during the ANE load generator, now `sysq load --ane` (fixtures in `Tests/SysqTests/Fixtures/`) contradicts the table above for M3:

- The group is `PMP0`, not `PMP`. There is no `PMP` group and no `ANE-DCS-BW` channel.
- The ANE state channels are `ANE-FAST-AF-BW`, `ANE-SLOW-AF-BW`, `ANE-FAST-AFR-BW`, `ANE-SLOW-AFR-BW` and `ANE-LNK{0,1}-{FAST,SLOW}-A`, in subgroups `FAB Floor` and `AFR Floor`. Channels named plain `ANE` record no residency at all.
- The first state, `VMIN`, is the floor. At idle every ANE channel spends 100 % of the interval in `VMIN`.
- Under load, `ANE-FAST-AF-BW` and `ANE-FAST-AFR-BW` leave the floor (about 60–72 % above `VMIN`); the `SLOW` channels stay within a few percent.
- So utilization = 1 − (`VMIN` residency ÷ total residency) works. Because only some channels move, sysq offers `--strategy max` (default: busiest channel), `af-bw` (busiest `-AF-BW` channel) and `average` (mean of all, about a third of `max` here).
- Energy Model `ANE0` (unit mJ) still updates on macOS 15: about 1.9–2.1 W under this load, 0 at idle.
- `SoC Stats | Cluster Power States | ANE0` (`INACT`/`ACT`) shows whether the ANE is powered, not whether it is busy: it reads 100 % `ACT` even when the ANE draws 0 W.

macmon and macpow recover CPU and ANE power differently: they read hidden AppleCLPC energy reports through IOReport. These use opaque IDs, so each chip and driver version needs its own mapping ([macmon](https://github.com/vladkens/macmon)).

## Design rules for the app

1. **Base the ANE gauge on PMP residency.** On macOS 27 it is the only source. On macOS 15 and 26, Energy Model watts still update: use them to cross-check the residency figure.
2. **Look in `PMP`, `PMP0` and `PMP1`, and match channels by name prefix.** Count each channel once (same group, subgroup and name) so duplicate subscriptions are not counted twice. Don't sum channels: that can exceed 100 %. Combine them with the selected strategy (see the M3 Max measurements above).
3. **Show the peak alongside the average.** Sample IOReport every 250 ms and plot the highest value in each 1-second bucket. Otherwise the bursts vanish and the graph looks dead.
4. **Where watts are shown, don't hardcode a maximum.** Seed it per chip and raise it whenever a higher value is measured. That avoids asitop's 200% bug. sysq seeds the peak by loading the Neural Engine for 10 s on the first run on a chip (2.23 W on M3 Max with the Vision load) and stores it per chip; see the README.
5. **Treat a zero as possibly unavailable.** On unsupported configurations a 0 can mean the counter is missing, not that the ANE is idle ([macmon](https://github.com/vladkens/macmon)). Show the gauge as unavailable when the channel is absent.
6. **Treat the numbers as estimates.** powermetrics/IOReport power figures are not calibrated ([Eclectic Light](https://eclecticlight.co/2025/09/02/how-much-power-does-visual-look-up-use/)). The graph shows the shape of the load correctly, not exact absolute values.

## Generating load for testing

Write a small Swift command-line tool that loads any Core ML model with `MLModelConfiguration().computeUnits = .cpuAndNeuralEngine` and calls `prediction` in a tight loop. That gives a repeatable, sustained ANE load. Use it to check the IOReport channel parsing and to measure the per-chip peak.

sysq implements this as `sysq load --ane`, using Vision's built-in image classifier pinned to the Neural Engine instead of a model file. It must create a new `VNImageRequestHandler` per request: a reused handler returns cached results at about 50,000 requests/s, which keeps the ANE powered but idle (0 W). With a fresh handler it runs about 180 requests/s of real inference.

To test the burst case, open a photo in Preview and use Visual Look Up.

Before writing the residency formula, build a small dump tool: subscribe to every IOReport group and print each channel's group, subgroup, name and state names. Run it once at idle and once under the Core ML loop, on both macOS 15 and macOS 27. The diff shows the floor-state names and which channels move with the ANE.
