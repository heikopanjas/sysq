# CPU Load Counters

Dec 9, 2026 · measured with `sysq dump` on M3 Max, macOS 15.8

## Utilization: per-core residency

IOReport group `CPU Stats`, subgroup `CPU Core Performance States`, has one state channel per core, named after its cluster: `ECPU000`–`ECPU030` (4 efficiency cores) and `PCPU000`–`PCPU140` (10 performance cores in two clusters, `PCPU0xx` and `PCPU1xx`).

Each core channel starts with two idle states, `DOWN` and `IDLE`, followed by its performance states (`V0P5`… on E cores, `V0P19`… on P cores). sysq counts everything outside `DOWN`, `IDLE` and `OFF` as busy:

utilization = 1 − (DOWN + IDLE) ÷ total residency

The CPU figure is the mean over all cores; the `E` and `P` cluster figures are the means over the cores whose name starts with that letter. Both P clusters are combined into `P`.

The same group also has `CPU Complex Performance States` (one channel per cluster: `ECPU`, `PCPU`, `PCPU1`). sysq does not use those; the per-core channels give the cluster figures directly.

## Power: Energy Model

Group `Energy Model`, unit mJ:

- `CPU Energy`: the total, used for CPU power.
- `EACC_CPU`, `PACC0_CPU`, `PACC1_CPU`: per cluster. They add up to `CPU Energy` (88 + 5 + 127 ≈ 218 mJ in one sample). sysq matches `<letters>ACC<digits>_CPU` and sums clusters of the same kind, so E = `EACC_CPU`, P = `PACC0_CPU` + `PACC1_CPU`.
- Per-core (`EACC_CPU0`, `PACC1_CPU3`…), SRAM (`…_SRAM`), complex (`…_CPM`) and fine-grained (`ECPUDTL…`, `PCPUDTL…`) channels are not used.

Per the ANE notes, macOS 27 stops updating the CPU Energy Model channels for unentitled processes; whether `CPU Stats` residency is gated too is unknown.

## Peak power

`sysq calibrate --cpu` runs SIMD multiply-add chains on every core for 10 s. On M3 Max that measured 23.8 W total (E 1.6 W, P 22.2 W). Heavier vector code can exceed this; `monitor` raises the stored peak when it does.
