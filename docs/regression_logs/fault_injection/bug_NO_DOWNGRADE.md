# Injected bug: NO_DOWNGRADE

**Bug added on purpose:** An owner keeps its copy as owned after sharing it.

**Result:** ✅ Detected. The log ends in `TEST FAILED`, which is the expected outcome for this run.

## Run

| Mesh | Cores | L1 sets | Seed | Errors logged | Stopped at (ns) |
|---|---:|---:|---:|---:|---:|
| 2x2 | 4 | 16 | 1 | 21 | 11,270 |

## Test phases

The testbench stops once it has counted more than 20 errors, so later phases do not run.

| # | Phase | Cycles | Outcome | Errors |
|---:|---|---:|---|---:|
| 1 | Directed MESI transitions |  | stopped here | 21 |

## Errors reported

Cache states: M = modified, E = exclusive, S = shared, I = invalid.

| # | Time (ns) | Phase | Check | What was wrong |
|---:|---:|---:|---|---|
| 1 | 11,080 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 2 | 11,090 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 3 | 11,100 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 4 | 11,100 | 1 | MESI state | M->S on remote read: core 0 at `0x1000` in M, expected S |
| 5 | 11,110 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 6 | 11,120 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 7 | 11,130 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 8 | 11,140 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 9 | 11,150 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 10 | 11,160 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 11 | 11,170 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 12 | 11,180 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 13 | 11,190 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 14 | 11,200 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 15 | 11,210 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 16 | 11,220 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 17 | 11,230 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 18 | 11,240 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 19 | 11,250 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 20 | 11,260 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |
| 21 | 11,270 | 1 | Single writer | Set 0, tag `0x10`: core 0 in M while core 1 in S |

## Raw log

Original file: [bug_NO_DOWNGRADE.log](bug_NO_DOWNGRADE.log)

```text
=== NoC cache coherence: 2x2 mesh, 16 L1 sets, seed 1 ===
[1] Directed MESI transitions
ERROR 11080000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11090000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11100000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11100000 M->S on remote read: core 0 addr 1000 state 3 expected 1
ERROR 11110000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11120000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11130000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11140000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11150000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11160000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11170000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11180000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11190000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11200000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11210000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11220000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11230000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11240000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11250000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11260000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
ERROR 11270000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1
Too many errors, stopping
TEST FAILED
tb/tb_noc_cc.sv:258: $finish called at 11270000 (1ps)
```
