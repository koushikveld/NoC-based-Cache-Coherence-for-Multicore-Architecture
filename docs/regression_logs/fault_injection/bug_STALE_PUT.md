# Injected bug: STALE_PUT

**Bug added on purpose:** An outdated eviction is treated as current.

**Result:** ✅ Detected. The log ends in `TEST FAILED`, which is the expected outcome for this run.

## Run

| Mesh | Cores | L1 sets | Seed | Errors logged | Stopped at (ns) |
|---|---:|---:|---:|---:|---:|
| 2x2 | 4 | 16 | 1 | 21 | 229,010 |

## Test phases

The testbench stops once it has counted more than 20 errors, so later phases do not run.

| # | Phase | Cycles | Outcome | Errors |
|---:|---|---:|---|---:|
| 1 | Directed MESI transitions |  | 0 errors so far | 0 |
| 2 | Unloaded latency, request to response |  |  | 0 |
| 3 | Atomic counter: 4 cores x 50 increments | 1,958 | counter = 200 (expected 200) | 0 |
| 4 | Spin lock: 4 cores x 15 critical sections | 5,869 | protected count = 60 (expected 60) | 0 |
| 5 | Producer / consumers: 20 messages | 10,650 |  | 0 |
| 6 | Random stress: 4 cores x 500 operations |  | stopped here | 21 |

## Errors reported

Cache states: M = modified, E = exclusive, S = shared, I = invalid.

| # | Time (ns) | Phase | Check | What was wrong |
|---:|---:|---:|---|---|
| 1 | 216,970 | 6 | Single writer | Set 1, tag `0x05`: core 0 in E while core 1 in M |
| 2 | 216,970 | 6 | Single writer | Set 1, tag `0x05`: core 1 in M while core 0 in E |
| 3 | 216,980 | 6 | Single writer | Set 1, tag `0x05`: core 0 in E while core 1 in M |
| 4 | 216,980 | 6 | Single writer | Set 1, tag `0x05`: core 1 in M while core 0 in E |
| 5 | 216,990 | 6 | Single writer | Set 1, tag `0x05`: core 0 in E while core 1 in M |
| 6 | 216,990 | 6 | Single writer | Set 1, tag `0x05`: core 1 in M while core 0 in E |
| 7 | 217,000 | 6 | Single writer | Set 1, tag `0x05`: core 0 in E while core 1 in M |
| 8 | 217,000 | 6 | Single writer | Set 1, tag `0x05`: core 1 in M while core 0 in E |
| 9 | 218,290 | 6 | Single writer | Set 1, tag `0x05`: core 0 in E while core 3 in E |
| 10 | 218,290 | 6 | Single writer | Set 1, tag `0x05`: core 3 in E while core 0 in E |
| 11 | 218,300 | 6 | Single writer | Set 1, tag `0x05`: core 0 in E while core 3 in E |
| 12 | 218,300 | 6 | Single writer | Set 1, tag `0x05`: core 3 in E while core 0 in E |
| 13 | 218,310 | 6 | Single writer | Set 1, tag `0x05`: core 0 in E while core 3 in E |
| 14 | 218,310 | 6 | Single writer | Set 1, tag `0x05`: core 3 in E while core 0 in E |
| 15 | 218,320 | 6 | Single writer | Set 1, tag `0x05`: core 0 in E while core 3 in E |
| 16 | 218,320 | 6 | Single writer | Set 1, tag `0x05`: core 3 in E while core 0 in E |
| 17 | 228,840 | 6 | Grant | Directory 3 grants M on line `0x003` while core 0 still holds it |
| 18 | 229,000 | 6 | Single writer | Set 3, tag `0x00`: core 0 in M while core 1 in M |
| 19 | 229,000 | 6 | Single writer | Set 3, tag `0x00`: core 1 in M while core 0 in M |
| 20 | 229,010 | 6 | Single writer | Set 3, tag `0x00`: core 0 in M while core 1 in M |
| 21 | 229,010 | 6 | Single writer | Set 3, tag `0x00`: core 1 in M while core 0 in M |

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
| Store upgrade, 1 other sharer | 53 |

## Raw log

Original file: [bug_STALE_PUT.log](bug_STALE_PUT.log)

```text
=== NoC cache coherence: 2x2 mesh, 16 L1 sets, seed 1 ===
[1] Directed MESI transitions
    errors so far: 0
[2] Unloaded latency, request to response
    load miss, home = local tile                 25 cycles
    load hit                                     4 cycles
    load miss, home 1 hop away                   33 cycles
    load miss, home at opposite corner           41 cycles
    store miss, line E in core 0 (3-hop c2c)     49 cycles
    load miss, line M in core 1 (3-hop c2c)      42 cycles
    store upgrade, 1 other sharer                53 cycles
[3] Atomic counter: 4 cores x 50 increments
    finished in 1958 cycles
    counter = 200
[4] Spin lock: 4 cores x 15 critical sections
    finished in 5869 cycles
    protected count = 60
[5] Producer / consumers: 20 messages
    finished in 10650 cycles
[6] Random stress: 4 cores x 500 operations
ERROR 216970000 SWMR: set 1 tag 05 core 0 state 2, core 1 state 3
ERROR 216970000 SWMR: set 1 tag 05 core 1 state 3, core 0 state 2
ERROR 216980000 SWMR: set 1 tag 05 core 0 state 2, core 1 state 3
ERROR 216980000 SWMR: set 1 tag 05 core 1 state 3, core 0 state 2
ERROR 216990000 SWMR: set 1 tag 05 core 0 state 2, core 1 state 3
ERROR 216990000 SWMR: set 1 tag 05 core 1 state 3, core 0 state 2
ERROR 217000000 SWMR: set 1 tag 05 core 0 state 2, core 1 state 3
ERROR 217000000 SWMR: set 1 tag 05 core 1 state 3, core 0 state 2
ERROR 218290000 SWMR: set 1 tag 05 core 0 state 2, core 3 state 2
ERROR 218290000 SWMR: set 1 tag 05 core 3 state 2, core 0 state 2
ERROR 218300000 SWMR: set 1 tag 05 core 0 state 2, core 3 state 2
ERROR 218300000 SWMR: set 1 tag 05 core 3 state 2, core 0 state 2
ERROR 218310000 SWMR: set 1 tag 05 core 0 state 2, core 3 state 2
ERROR 218310000 SWMR: set 1 tag 05 core 3 state 2, core 0 state 2
ERROR 218320000 SWMR: set 1 tag 05 core 0 state 2, core 3 state 2
ERROR 218320000 SWMR: set 1 tag 05 core 3 state 2, core 0 state 2
ERROR 228840000 GRANT: directory 3 grants M on line 003, core 0 still holds it
ERROR 229000000 SWMR: set 3 tag 00 core 0 state 3, core 1 state 3
ERROR 229000000 SWMR: set 3 tag 00 core 1 state 3, core 0 state 3
ERROR 229010000 SWMR: set 3 tag 00 core 0 state 3, core 1 state 3
ERROR 229010000 SWMR: set 3 tag 00 core 1 state 3, core 0 state 3
Too many errors, stopping
TEST FAILED
tb/tb_noc_cc.sv:258: $finish called at 229010000 (1ps)
```
