# Injected bug: WB_DATA_LOST

**Bug added on purpose:** Written-back data never reaches memory.

**Result:** ✅ Detected. The log ends in `TEST FAILED`, which is the expected outcome for this run.

## Run

| Mesh | Cores | L1 sets | Seed | Errors logged | Stopped at (ns) |
|---|---:|---:|---:|---:|---:|
| 2x2 | 4 | 16 | 1 | 21 | 103,800 |

## Test phases

The testbench stops once it has counted more than 20 errors, so later phases do not run.

| # | Phase | Cycles | Outcome | Errors |
|---:|---|---:|---|---:|
| 1 | Directed MESI transitions |  | 3 errors so far | 3 |
| 2 | Unloaded latency, request to response |  |  | 0 |
| 3 | Atomic counter: 4 cores x 50 increments | 1,958 | counter = 200 (expected 200) | 0 |
| 4 | Spin lock: 4 cores x 15 critical sections | 6,103 | protected count = 60 (expected 60) | 14 |
| 5 | Producer / consumers: 20 messages |  | stopped here | 4 |

## Errors reported

Cache states: M = modified, E = exclusive, S = shared, I = invalid.

| # | Time (ns) | Phase | Check | What was wrong |
|---:|---:|---:|---|---|
| 1 | 12,415 | 1 | Data value | Core 0, atomic add at `0x1000`: got `0x00000000`, expected `0x00001111` |
| 2 | 13,425 | 1 | Data value | Core 1, load at `0x1000`: got `0x00000001`, expected `0x00001112` |
| 3 | 13,915 | 1 | Data value | Core 0, load at `0x1000`: got `0x00000001`, expected `0x00001112` |
| 4 | 42,695 | 4 | Data value | Core 0, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 5 | 43,025 | 4 | Data value | Core 2, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 6 | 46,285 | 4 | Data value | Core 3, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 7 | 46,615 | 4 | Data value | Core 2, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 8 | 49,885 | 4 | Data value | Core 0, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 9 | 50,215 | 4 | Data value | Core 2, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 10 | 53,475 | 4 | Data value | Core 3, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 11 | 53,805 | 4 | Data value | Core 2, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 12 | 57,075 | 4 | Data value | Core 0, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 13 | 57,405 | 4 | Data value | Core 2, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 14 | 60,665 | 4 | Data value | Core 3, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 15 | 60,995 | 4 | Data value | Core 2, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 16 | 64,265 | 4 | Data value | Core 0, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 17 | 64,595 | 4 | Data value | Core 2, load at `0x0210`: got `0x00000000`, expected `0x00000001` |
| 18 | 103,675 | 5 | Data value | Core 1, load at `0x0330`: got `0x00000000`, expected `0x00000001` |
| 19 | 103,715 | 5 | Data value | Core 1, load at `0x0330`: got `0x00000000`, expected `0x00000001` |
| 20 | 103,755 | 5 | Data value | Core 1, load at `0x0330`: got `0x00000000`, expected `0x00000001` |
| 21 | 103,795 | 5 | Data value | Core 1, load at `0x0330`: got `0x00000000`, expected `0x00000001` |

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

Original file: [bug_WB_DATA_LOST.log](bug_WB_DATA_LOST.log)

```text
=== NoC cache coherence: 2x2 mesh, 16 L1 sets, seed 1 ===
[1] Directed MESI transitions
ERROR 12415000 core 0 op 2 addr 1000: got 00000000 expected 00001111
ERROR 13425000 core 1 op 0 addr 1000: got 00000001 expected 00001112
ERROR 13915000 core 0 op 0 addr 1000: got 00000001 expected 00001112
    errors so far: 3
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
ERROR 42695000 core 0 op 0 addr 0210: got 00000000 expected 00000001
ERROR 43025000 core 2 op 0 addr 0210: got 00000000 expected 00000001
ERROR 46285000 core 3 op 0 addr 0210: got 00000000 expected 00000001
ERROR 46615000 core 2 op 0 addr 0210: got 00000000 expected 00000001
ERROR 49885000 core 0 op 0 addr 0210: got 00000000 expected 00000001
ERROR 50215000 core 2 op 0 addr 0210: got 00000000 expected 00000001
ERROR 53475000 core 3 op 0 addr 0210: got 00000000 expected 00000001
ERROR 53805000 core 2 op 0 addr 0210: got 00000000 expected 00000001
ERROR 57075000 core 0 op 0 addr 0210: got 00000000 expected 00000001
ERROR 57405000 core 2 op 0 addr 0210: got 00000000 expected 00000001
ERROR 60665000 core 3 op 0 addr 0210: got 00000000 expected 00000001
ERROR 60995000 core 2 op 0 addr 0210: got 00000000 expected 00000001
ERROR 64265000 core 0 op 0 addr 0210: got 00000000 expected 00000001
ERROR 64595000 core 2 op 0 addr 0210: got 00000000 expected 00000001
    finished in 6103 cycles
    protected count = 60
[5] Producer / consumers: 20 messages
ERROR 103675000 core 1 op 0 addr 0330: got 00000000 expected 00000001
ERROR 103715000 core 1 op 0 addr 0330: got 00000000 expected 00000001
ERROR 103755000 core 1 op 0 addr 0330: got 00000000 expected 00000001
ERROR 103795000 core 1 op 0 addr 0330: got 00000000 expected 00000001
Too many errors, stopping
TEST FAILED
tb/tb_noc_cc.sv:258: $finish called at 103800000 (1ps)
```
