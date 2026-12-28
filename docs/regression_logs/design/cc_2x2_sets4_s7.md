# Full-system test: 2x2 mesh, 4 L1 sets, seed 7

**Result:** ✅ Passed

## Run

| Mesh | Cores | L1 sets | Seed | Checks | Errors | Cycles |
|---|---:|---:|---:|---:|---:|---:|
| 2x2 | 4 | 4 | 7 | 5,320 | 0 | 74,533 |

## Test phases

| # | Phase | Cycles | Outcome |
|---:|---|---:|---|
| 1 | Directed MESI transitions |  | 0 errors so far |
| 2 | Unloaded latency, request to response |  |  |
| 3 | Atomic counter: 4 cores x 50 increments | 1,958 | counter = 200 (expected 200) |
| 4 | Spin lock: 4 cores x 15 critical sections | 5,869 | protected count = 60 (expected 60) |
| 5 | Producer / consumers: 20 messages | 9,989 |  |
| 6 | Random stress: 4 cores x 750 operations | 44,760 |  |
| 7 | Read back every touched word |  | 265 words read |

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

## Cache activity

| Hits | Misses | Upgrades | Owned evictions | Invalidations | Cache-to-cache transfers |
|---:|---:|---:|---:|---:|---:|
| 2,862 | 3,299 | 133 | 1,634 | 802 | 946 |

## Rare race conditions reached

| Forward served from write-back buffer | Stale PUT at directory | Invalidated during upgrade |
|---:|---:|---:|
| 184 | 184 | 19 |

## Raw log

Original file: [cc_2x2_sets4_s7.log](cc_2x2_sets4_s7.log)

```text
=== NoC cache coherence: 2x2 mesh, 4 L1 sets, seed 7 ===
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
    finished in 9989 cycles
[6] Random stress: 4 cores x 750 operations
    finished in 44760 cycles
[7] Read back every touched word
    265 words read
--- Statistics ---
    hits=2862 misses=3299 upgrades=133 owned_evictions=1634
    invalidations=802 cache_to_cache=946
--- Race coverage ---
    forward hit write-back buffer=184 stale PUT at directory=184 INV during upgrade=19
--- checks=5320 errors=0 cycles=74533
TEST PASSED
tb/tb_noc_cc.sv:495: $finish called at 745335000 (1ps)
```
