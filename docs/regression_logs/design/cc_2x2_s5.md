# Full-system test: 2x2 mesh, 16 L1 sets, seed 5

**Result:** ✅ Passed

## Run

| Mesh | Cores | L1 sets | Seed | Checks | Errors | Cycles |
|---|---:|---:|---:|---:|---:|---:|
| 2x2 | 4 | 16 | 5 | 8,650 | 0 | 75,472 |

## Test phases

| # | Phase | Cycles | Outcome |
|---:|---|---:|---|
| 1 | Directed MESI transitions |  | 0 errors so far |
| 2 | Unloaded latency, request to response |  |  |
| 3 | Atomic counter: 4 cores x 50 increments | 1,958 | counter = 200 (expected 200) |
| 4 | Spin lock: 4 cores x 15 critical sections | 5,869 | protected count = 60 (expected 60) |
| 5 | Producer / consumers: 20 messages | 10,650 |  |
| 6 | Random stress: 4 cores x 750 operations | 44,439 |  |
| 7 | Read back every touched word |  | 280 words read |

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
| 6,184 | 3,274 | 145 | 1,570 | 841 | 972 |

## Rare race conditions reached

| Forward served from write-back buffer | Stale PUT at directory | Invalidated during upgrade |
|---:|---:|---:|
| 123 | 123 | 23 |

## Raw log

Original file: [cc_2x2_s5.log](cc_2x2_s5.log)

```text
=== NoC cache coherence: 2x2 mesh, 16 L1 sets, seed 5 ===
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
[6] Random stress: 4 cores x 750 operations
    finished in 44439 cycles
[7] Read back every touched word
    280 words read
--- Statistics ---
    hits=6184 misses=3274 upgrades=145 owned_evictions=1570
    invalidations=841 cache_to_cache=972
--- Race coverage ---
    forward hit write-back buffer=123 stale PUT at directory=123 INV during upgrade=23
--- checks=8650 errors=0 cycles=75472
TEST PASSED
tb/tb_noc_cc.sv:495: $finish called at 754725000 (1ps)
```
