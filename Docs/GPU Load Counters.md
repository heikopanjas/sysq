# GPU Load Counters

Dec 9, 2026 · measured with `sysq dump` on M3 Max, macOS 15.8

## Utilization: performance-state residency

IOReport group `GPU Stats`, subgroup `GPU Performance States`, channel `GPUPH` has the states `OFF`, `P1`…`P15`. Its first state, `OFF`, is the idle floor, the same pattern as the ANE PMP channels:

utilization = 1 − OFF ÷ total residency

At idle with a display attached the GPU spends a few percent outside `OFF` (about 5–6 % here).

Other channels in the group that sysq does not use: `BSTGPUPH` (boost controller, no `OFF` time), `GPU_SW` (software states, mirrors `GPUPH` with `SW_` names), `GPU Active Time` (histogram, format 3, not decoded).

## Power: Energy Model

Group `Energy Model`, channel `GPU Energy`, unit **nJ** (unlike the mJ of the CPU and ANE channels). Per the ANE notes, `GPU Energy` is the one Energy Model counter that keeps updating on macOS 27 without the private entitlement.

## Peak power

`sysq calibrate --gpu` runs a Metal compute kernel of multiply-add chains over 2²⁰ threads for 10 s. On M3 Max that measured 21.4 W. Memory-bound or mixed render workloads may draw more; `monitor` raises the stored peak when they do.
