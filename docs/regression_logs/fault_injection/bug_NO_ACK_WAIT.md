# Injected bug: NO_ACK_WAIT

**Bug added on purpose:** Write permission is given before other copies are gone.

**Result:** ✅ Detected. The log ends in `TEST FAILED`, which is the expected outcome for this run.

## Run

| Mesh | Cores | L1 sets | Seed | Errors logged | Stopped at (ns) |
|---|---:|---:|---:|---:|---:|
| 2x2 | 4 | 16 | 1 | 21 | 44,160 |

## Test phases

The testbench stops once it has counted more than 20 errors, so later phases do not run.

| # | Phase | Cycles | Outcome | Errors |
|---:|---|---:|---|---:|
| 1 | Directed MESI transitions |  | 3 errors so far | 3 |
| 2 | Unloaded latency, request to response |  |  | 1 |
| 3 | Atomic counter: 4 cores x 50 increments | 1,958 | counter = 200 (expected 200) | 0 |
| 4 | Spin lock: 4 cores x 15 critical sections |  | stopped here | 17 |

## Errors reported

Cache states: M = modified, E = exclusive, S = shared, I = invalid.

| # | Time (ns) | Phase | Check | What was wrong |
|---:|---:|---:|---|---|
| 1 | 11,390 | 1 | Grant | Directory 0 grants M on line `0x100` while core 0 still holds it |
| 2 | 11,390 | 1 | Grant | Directory 0 grants M on line `0x100` while core 1 still holds it |
| 3 | 13,910 | 1 | Grant | Directory 0 grants M on line `0x100` while core 0 still holds it |
| 4 | 19,030 | 2 | Grant | Directory 0 grants M on line `0x200` while core 1 still holds it |
| 5 | 42,640 | 4 | Grant | Directory 1 grants M on line `0x021` while core 0 still holds it |
| 6 | 42,640 | 4 | Grant | Directory 1 grants M on line `0x021` while core 2 still holds it |
| 7 | 42,640 | 4 | Grant | Directory 1 grants M on line `0x021` while core 3 still holds it |
| 8 | 42,760 | 4 | Single writer | Set 1, tag `0x02`: core 1 in M while core 2 in S |
| 9 | 42,760 | 4 | Single writer | Set 1, tag `0x02`: core 1 in M while core 3 in S |
| 10 | 42,765 | 4 | Data value | Core 2, load at `0x0210`: got `0x00000001`, expected `0x00000000` |
| 11 | 42,770 | 4 | Single writer | Set 1, tag `0x02`: core 1 in M while core 2 in S |
| 12 | 42,770 | 4 | Single writer | Set 1, tag `0x02`: core 1 in M while core 3 in S |
| 13 | 42,780 | 4 | Single writer | Set 1, tag `0x02`: core 1 in M while core 2 in S |
| 14 | 42,790 | 4 | Single writer | Set 1, tag `0x02`: core 1 in M while core 2 in S |
| 15 | 44,030 | 4 | Grant | Directory 1 grants M on line `0x021` while core 0 still holds it |
| 16 | 44,030 | 4 | Grant | Directory 1 grants M on line `0x021` while core 2 still holds it |
| 17 | 44,030 | 4 | Grant | Directory 1 grants M on line `0x021` while core 3 still holds it |
| 18 | 44,150 | 4 | Single writer | Set 1, tag `0x02`: core 1 in M while core 2 in S |
| 19 | 44,150 | 4 | Single writer | Set 1, tag `0x02`: core 1 in M while core 3 in S |
| 20 | 44,160 | 4 | Single writer | Set 1, tag `0x02`: core 1 in M while core 2 in S |
| 21 | 44,160 | 4 | Single writer | Set 1, tag `0x02`: core 1 in M while core 3 in S |

## Unloaded latency

c2c = cache-to-cache transfer.

| Access | Cycles |
|---|---:|
| Load miss, home = local tile | 25 |
| Load hit | 4 |
| Load miss, home 1 hop away | 33 |
| Load miss, home at opposite corner | 41 |
| Store miss, line E in core 0 (3-hop c2c) | 49 |
| Load miss, line M in core 1 (3-hop c2c) | 42 |
| Store upgrade, 1 other sharer | 30 |

## Raw log

Original file: [bug_NO_ACK_WAIT.log](bug_NO_ACK_WAIT.log)

```text
=== NoC cache coherence: 2x2 mesh, 16 L1 sets, seed 1 ===
[1] Directed MESI transitions
ERROR 11390000 GRANT: directory 0 grants M on line 100, core 0 still holds it
ERROR 11390000 GRANT: directory 0 grants M on line 100, core 1 still holds it
ERROR 13910000 GRANT: directory 0 grants M on line 100, core 0 still holds it
    errors so far: 3
[2] Unloaded latency, request to response
    load miss, home = local tile                 25 cycles
    load hit                                     4 cycles
    load miss, home 1 hop away                   33 cycles
    load miss, home at opposite corner           41 cycles
    store miss, line E in core 0 (3-hop c2c)     49 cycles
    load miss, line M in core 1 (3-hop c2c)      42 cycles
ERROR 19030000 GRANT: directory 0 grants M on line 200, core 1 still holds it
    store upgrade, 1 other sharer                30 cycles
[3] Atomic counter: 4 cores x 50 increments
    finished in 1958 cycles
    counter = 200
[4] Spin lock: 4 cores x 15 critical sections
ERROR 42640000 GRANT: directory 1 grants M on line 021, core 0 still holds it
ERROR 42640000 GRANT: directory 1 grants M on line 021, core 2 still holds it
ERROR 42640000 GRANT: directory 1 grants M on line 021, core 3 still holds it
ERROR 42760000 SWMR: set 1 tag 02 core 1 state 3, core 2 state 1
ERROR 42760000 SWMR: set 1 tag 02 core 1 state 3, core 3 state 1
ERROR 42765000 core 2 op 0 addr 0210: got 00000001 expected 00000000
ERROR 42770000 SWMR: set 1 tag 02 core 1 state 3, core 2 state 1
ERROR 42770000 SWMR: set 1 tag 02 core 1 state 3, core 3 state 1
ERROR 42780000 SWMR: set 1 tag 02 core 1 state 3, core 2 state 1
ERROR 42790000 SWMR: set 1 tag 02 core 1 state 3, core 2 state 1
ERROR 44030000 GRANT: directory 1 grants M on line 021, core 0 still holds it
ERROR 44030000 GRANT: directory 1 grants M on line 021, core 2 still holds it
ERROR 44030000 GRANT: directory 1 grants M on line 021, core 3 still holds it
ERROR 44150000 SWMR: set 1 tag 02 core 1 state 3, core 2 state 1
ERROR 44150000 SWMR: set 1 tag 02 core 1 state 3, core 3 state 1
ERROR 44160000 SWMR: set 1 tag 02 core 1 state 3, core 2 state 1
ERROR 44160000 SWMR: set 1 tag 02 core 1 state 3, core 3 state 1
Too many errors, stopping
TEST FAILED
tb/tb_noc_cc.sv:258: $finish called at 44160000 (1ps)
```
