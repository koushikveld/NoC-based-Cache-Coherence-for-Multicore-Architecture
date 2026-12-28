# Full-system test: 2x2 mesh, 4 L1 sets, seed 8

**Result:** ✅ Passed

## Run

| Mesh | Cores | L1 sets | Seed | Checks | Errors | Cycles |
|---|---:|---:|---:|---:|---:|---:|
| 2x2 | 4 | 4 | 8 | 5,401 | 0 | 74,624 |

## Test phases

| # | Phase | Cycles | Outcome |
|---:|---|---:|---|
| 1 | Directed MESI transitions |  | 0 errors so far |
| 2 | Unloaded latency, request to response |  |  |
| 3 | Atomic counter: 4 cores x 50 increments | 1,958 | counter = 200 (expected 200) |
| 4 | Spin lock: 4 cores x 15 critical sections | 5,869 | protected count = 60 (expected 60) |
| 5 | Producer / consumers: 20 messages | 9,989 |  |
| 6 | Random stress: 4 cores x 750 operations | 44,293 |  |
| 7 | Read back every touched word |  | 276 words read |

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
| 2,859 | 3,303 | 143 | 1,702 | 758 | 940 |

## Rare race conditions reached

| Forward served from write-back buffer | Stale PUT at directory | Invalidated during upgrade |
|---:|---:|---:|
| 204 | 204 | 19 |

## Raw log

Original file: [cc_2x2_sets4_s8.log](cc_2x2_sets4_s8.log)

```text
=== NoC cache coherence: 2x2 mesh, 4 L1 sets, seed 8 ===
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
    finished in 44293 cycles
[7] Read back every touched word
    276 words read
--- Statistics ---
    hits=2859 misses=3303 upgrades=143 owned_evictions=1702
    invalidations=758 cache_to_cache=940
--- Race coverage ---
    forward hit write-back buffer=204 stale PUT at directory=204 INV during upgrade=19
--- checks=5401 errors=0 cycles=74624
TEST PASSED
tb/tb_noc_cc.sv:495: $finish called at 746245000 (1ps)
```
