# Full-system test: 4x2 mesh, 16 L1 sets, seed 3

**Result:** ✅ Passed

## Run

| Mesh | Cores | L1 sets | Seed | Checks | Errors | Cycles |
|---|---:|---:|---:|---:|---:|---:|
| 4x2 | 8 | 16 | 3 | 23,101 | 0 | 75,131 |

## Test phases

| # | Phase | Cycles | Outcome |
|---:|---|---:|---|
| 1 | Directed MESI transitions |  | 0 errors so far |
| 2 | Unloaded latency, request to response |  |  |
| 3 | Atomic counter: 8 cores x 50 increments | 4,173 | counter = 400 (expected 400) |
| 4 | Spin lock: 8 cores x 15 critical sections | 19,493 | protected count = 120 (expected 120) |
| 5 | Producer / consumers: 20 messages | 18,750 |  |
| 6 | Random stress: 8 cores x 200 operations | 22,922 |  |
| 7 | Read back every touched word |  | 189 words read |

## Unloaded latency

c2c = cache-to-cache transfer.

| Access | Cycles |
|---|---:|
| Load miss, home = local tile | 25 |
| Load hit | 4 |
| Load miss, home 1 hop away | 33 |
| Load miss, home at opposite corner | 57 |
| Store miss, line E in core 0 (3-hop c2c) | 49 |
| Load miss, line M in core 1 (3-hop c2c) | 42 |
| Store upgrade, 1 other sharer | 53 |

## Cache activity

| Hits | Misses | Upgrades | Owned evictions | Invalidations | Cache-to-cache transfers |
|---:|---:|---:|---:|---:|---:|
| 21,200 | 2,435 | 207 | 560 | 1,189 | 988 |

## Rare race conditions reached

| Forward served from write-back buffer | Stale PUT at directory | Invalidated during upgrade |
|---:|---:|---:|
| 102 | 102 | 77 |

## Raw log

Original file: [cc_4x2_s3.log](cc_4x2_s3.log)

```text
=== NoC cache coherence: 4x2 mesh, 16 L1 sets, seed 3 ===
[1] Directed MESI transitions
    errors so far: 0
[2] Unloaded latency, request to response
    load miss, home = local tile                 25 cycles
    load hit                                     4 cycles
    load miss, home 1 hop away                   33 cycles
    load miss, home at opposite corner           57 cycles
    store miss, line E in core 0 (3-hop c2c)     49 cycles
    load miss, line M in core 1 (3-hop c2c)      42 cycles
    store upgrade, 1 other sharer                53 cycles
[3] Atomic counter: 8 cores x 50 increments
    finished in 4173 cycles
    counter = 400
[4] Spin lock: 8 cores x 15 critical sections
    finished in 19493 cycles
    protected count = 120
[5] Producer / consumers: 20 messages
    finished in 18750 cycles
[6] Random stress: 8 cores x 200 operations
    finished in 22922 cycles
[7] Read back every touched word
    189 words read
--- Statistics ---
    hits=21200 misses=2435 upgrades=207 owned_evictions=560
    invalidations=1189 cache_to_cache=988
--- Race coverage ---
    forward hit write-back buffer=102 stale PUT at directory=102 INV during upgrade=77
--- checks=23101 errors=0 cycles=75131
TEST PASSED
tb/tb_noc_cc.sv:495: $finish called at 751315000 (1ps)
```
