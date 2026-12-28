# Injected bug: INV_IGNORED

**Bug added on purpose:** A cache ignores an invalidation.

**Result:** ✅ Detected. The log ends in `TEST FAILED`, which is the expected outcome for this run.

## Run

| Mesh | Cores | L1 sets | Seed | Errors logged | Stopped at (ns) |
|---|---:|---:|---:|---:|---:|
| 2x2 | 4 | 16 | 1 | 22 | 11,910 |

## Test phases

The testbench stops once it has counted more than 20 errors, so later phases do not run.

| # | Phase | Cycles | Outcome | Errors |
|---:|---|---:|---|---:|
| 1 | Directed MESI transitions |  | stopped here | 22 |

## Errors reported

Cache states: M = modified, E = exclusive, S = shared, I = invalid.

| # | Time (ns) | Phase | Check | What was wrong |
|---:|---:|---:|---|---|
| 1 | 11,630 | 1 | Grant | Directory 0 grants M on line `0x100` while core 0 still holds it |
| 2 | 11,630 | 1 | Grant | Directory 0 grants M on line `0x100` while core 1 still holds it |
| 3 | 11,830 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 0 in S |
| 4 | 11,830 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 1 in S |
| 5 | 11,840 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 0 in S |
| 6 | 11,840 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 1 in S |
| 7 | 11,850 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 0 in S |
| 8 | 11,850 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 1 in S |
| 9 | 11,850 | 1 | MESI state | S->I on remote write: core 0 at `0x1000` in S, expected I |
| 10 | 11,860 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 0 in S |
| 11 | 11,860 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 1 in S |
| 12 | 11,870 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 0 in S |
| 13 | 11,870 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 1 in S |
| 14 | 11,870 | 1 | MESI state | S->I on remote write: core 1 at `0x1000` in S, expected I |
| 15 | 11,880 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 0 in S |
| 16 | 11,880 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 1 in S |
| 17 | 11,890 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 0 in S |
| 18 | 11,890 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 1 in S |
| 19 | 11,900 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 0 in S |
| 20 | 11,900 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 1 in S |
| 21 | 11,910 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 0 in S |
| 22 | 11,910 | 1 | Single writer | Set 0, tag `0x10`: core 3 in M while core 1 in S |

## Raw log

Original file: [bug_INV_IGNORED.log](bug_INV_IGNORED.log)

```text
=== NoC cache coherence: 2x2 mesh, 16 L1 sets, seed 1 ===
[1] Directed MESI transitions
ERROR 11630000 GRANT: directory 0 grants M on line 100, core 0 still holds it
ERROR 11630000 GRANT: directory 0 grants M on line 100, core 1 still holds it
ERROR 11830000 SWMR: set 0 tag 10 core 3 state 3, core 0 state 1
ERROR 11830000 SWMR: set 0 tag 10 core 3 state 3, core 1 state 1
ERROR 11840000 SWMR: set 0 tag 10 core 3 state 3, core 0 state 1
ERROR 11840000 SWMR: set 0 tag 10 core 3 state 3, core 1 state 1
ERROR 11850000 SWMR: set 0 tag 10 core 3 state 3, core 0 state 1
ERROR 11850000 SWMR: set 0 tag 10 core 3 state 3, core 1 state 1
ERROR 11850000 S->I on remote write: core 0 addr 1000 state 1 expected 0
ERROR 11860000 SWMR: set 0 tag 10 core 3 state 3, core 0 state 1
ERROR 11860000 SWMR: set 0 tag 10 core 3 state 3, core 1 state 1
ERROR 11870000 SWMR: set 0 tag 10 core 3 state 3, core 0 state 1
ERROR 11870000 SWMR: set 0 tag 10 core 3 state 3, core 1 state 1
ERROR 11870000 S->I on remote write: core 1 addr 1000 state 1 expected 0
ERROR 11880000 SWMR: set 0 tag 10 core 3 state 3, core 0 state 1
ERROR 11880000 SWMR: set 0 tag 10 core 3 state 3, core 1 state 1
ERROR 11890000 SWMR: set 0 tag 10 core 3 state 3, core 0 state 1
ERROR 11890000 SWMR: set 0 tag 10 core 3 state 3, core 1 state 1
ERROR 11900000 SWMR: set 0 tag 10 core 3 state 3, core 0 state 1
ERROR 11900000 SWMR: set 0 tag 10 core 3 state 3, core 1 state 1
ERROR 11910000 SWMR: set 0 tag 10 core 3 state 3, core 0 state 1
ERROR 11910000 SWMR: set 0 tag 10 core 3 state 3, core 1 state 1
Too many errors, stopping
TEST FAILED
tb/tb_noc_cc.sv:258: $finish called at 11910000 (1ps)
```
