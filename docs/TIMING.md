# Timing

**Result: positive slack, +0.51 ns at 100 MHz** for the complete 4-core (2x2) design.
The longest path takes 9.49 ns, so the maximum clock is 105.37 MHz.

| | First version | Pipelined version |
|---|---:|---:|
| Longest path | 25.86 ns | 9.49 ns |
| Maximum clock | 38.67 MHz | 105.37 MHz |
| Slack at 100 MHz (10 ns) | -15.86 ns | **+0.51 ns** |

| Item | Value |
|---|---|
| Device | Lattice ECP5-85F, speed grade 6 |
| Tools | Yosys 0.72 with slang, nextpnr-ecp5 0.11.1 (OSS CAD Suite) |
| Logic cells | 26,863 of 83,640 (32%) |
| Flip-flops | 16,284 of 83,640 (19%) |
| Block RAMs | 36 of 208 (17%) |

The [place-and-route log](timing/place_and_route.log) has the full critical path.

## What changed

- **Router:** four pipeline stages. The output port is computed before the input FIFO, the
  arbiter decision is registered, and the flit crosses the switch in its own cycle.
- **Flow control:** a FIFO signals "stop" early, while it still has room for flits already on
  the way. No stall signal has to cross from one router to the next within a cycle.
- **Forward network:** forwards carry no data, so these links are 28 bits wide, not 156.
- **L1 cache:** tag check, arithmetic, merge and write are separate stages. Forwards from the
  directory have their own small pipeline.
- **Directory:** the block-RAM output and write port are registered.

## What it cost

Each access takes more cycles; a load hit takes 4 instead of 3 and a miss about 2.5 to 3.1 times
as many. The clock is about 2.7 times faster, so the regression workload (2x2, seed 1) takes
about the same time: 28,310 cycles at 38.67 MHz is 0.73 ms, and 75,227 cycles at 105.37 MHz is
0.71 ms. The gain is a design that meets a 100 MHz clock, not a faster program.

## Limits of this result

- It is a place-and-route estimate. The design has not been run on a board.
- Only paths inside the design are covered (`--out-of-context`): no pins are assigned.
- The result depends on placement. The tool was given a harder target than 100 MHz, because
  it stops improving a path once the target is met. Three such runs all met 100 MHz:

| Target given to the tool | Seed | Maximum clock | Slack at 100 MHz |
|---:|---:|---:|---:|
| 112 MHz | 3 | 100.17 MHz | +0.02 ns |
| 112 MHz | 1 | 104.46 MHz | +0.43 ns |
| 118 MHz | 3 | 105.37 MHz | +0.51 ns |

  With the target set to exactly 100 MHz, two runs ended just short, at 98.88 and 99.61 MHz.

## Reproducing it

From the project folder, with the OSS CAD Suite on the path:

```
mkdir -p sim
yosys -p "read_slang -DSYNTHESIS --top noc_cc_top $(tr '\n' ' ' < files.f); synth_ecp5 -top noc_cc_top -json sim/top.json"
nextpnr-ecp5 --85k --package CABGA756 --speed 6 --out-of-context --lpf-allow-unconstrained \
  --json sim/top.json --freq 118 --timing-allow-fail --seed 3 --threads 3 --parallel-refine \
  --router router2 --router2-alt-weights --tmg-ripup
```

nextpnr compares the result with the 118 MHz it was given, so its last lines say `FAIL at
118.00 MHz`. The number to compare with 100 MHz is the maximum frequency on the same line.