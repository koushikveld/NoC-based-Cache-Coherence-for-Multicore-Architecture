# Full-system test: 4x4 mesh, 16 L1 sets, seed 2

**Result:** ✅ Passed

## Run

| Mesh | Cores | L1 sets | Seed | Checks | Errors | Cycles |
|---|---:|---:|---:|---:|---:|---:|
| 4x4 | 16 | 16 | 2 | 118,714 | 0 | 140,905 |

## Test phases

| # | Phase | Cycles | Outcome |
|---:|---|---:|---|
| 1 | Directed MESI transitions |  | 0 errors so far |
| 2 | Unloaded latency, request to response |  |  |
| 3 | Atomic counter: 16 cores x 50 increments | 8,309 | counter = 800 (expected 800) |
| 4 | Spin lock: 16 cores x 15 critical sections | 73,699 | protected count = 240 (expected 240) |
| 5 | Producer / consumers: 20 messages | 35,421 |  |
| 6 | Random stress: 16 cores x 50 operations | 13,837 |  |
| 7 | Read back every touched word |  | 160 words read |

## Unloaded latency

c2c = cache-to-cache transfer.

| Access | Cycles |
|---|---:|
| Load miss, home = local tile | 25 |
| Load hit | 4 |
| Load miss, home 1 hop away | 33 |
| Load miss, home at opposite corner | 73 |
| Store miss, line E in core 0 (3-hop c2c) | 49 |
| Load miss, line M in core 1 (3-hop c2c) | 42 |
| Store upgrade, 1 other sharer | 53 |

## Cache activity

| Hits | Misses | Upgrades | Owned evictions | Invalidations | Cache-to-cache transfers |
|---:|---:|---:|---:|---:|---:|
| 116,066 | 3,037 | 377 | 246 | 2,113 | 1,199 |

## Rare race conditions reached

| Forward served from write-back buffer | Stale PUT at directory | Invalidated during upgrade |
|---:|---:|---:|
| 62 | 62 | 194 |

## Raw log

Original file: [cc_4x4_s2.log](cc_4x4_s2.log)

```text
=== NoC cache coherence: 4x4 mesh, 16 L1 sets, seed 2 ===
[1] Directed MESI transitions
    errors so far: 0
[2] Unloaded latency, request to response
    load miss, home = local tile                 25 cycles
    load hit                                     4 cycles
    load miss, home 1 hop away                   33 cycles
    load miss, home at opposite corner           73 cycles
    store miss, line E in core 0 (3-hop c2c)     49 cycles
    load miss, line M in core 1 (3-hop c2c)      42 cycles
    store upgrade, 1 other sharer                53 cycles
[3] Atomic counter: 16 cores x 50 increments
    finished in 8309 cycles
    counter = 800
[4] Spin lock: 16 cores x 15 critical sections
    finished in 73699 cycles
    protected count = 240
[5] Producer / consumers: 20 messages
    finished in 35421 cycles
[6] Random stress: 16 cores x 50 operations
    finished in 13837 cycles
[7] Read back every touched word
    160 words read
--- Statistics ---
    hits=116066 misses=3037 upgrades=377 owned_evictions=246
    invalidations=2113 cache_to_cache=1199
--- Race coverage ---
    forward hit write-back buffer=62 stale PUT at directory=62 INV during upgrade=194
--- checks=118714 errors=0 cycles=140905
TEST PASSED
tb/tb_noc_cc.sv:495: $finish called at 1409055000 (1ps)
```
