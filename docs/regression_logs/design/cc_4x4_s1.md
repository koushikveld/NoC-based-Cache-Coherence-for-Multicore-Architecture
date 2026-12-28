# Full-system test: 4x4 mesh, 16 L1 sets, seed 1

**Result:** ✅ Passed

## Run

| Mesh | Cores | L1 sets | Seed | Checks | Errors | Cycles |
|---|---:|---:|---:|---:|---:|---:|
| 4x4 | 16 | 16 | 1 | 118,698 | 0 | 140,189 |

## Test phases

| # | Phase | Cycles | Outcome |
|---:|---|---:|---|
| 1 | Directed MESI transitions |  | 0 errors so far |
| 2 | Unloaded latency, request to response |  |  |
| 3 | Atomic counter: 16 cores x 50 increments | 8,309 | counter = 800 (expected 800) |
| 4 | Spin lock: 16 cores x 15 critical sections | 73,699 | protected count = 240 (expected 240) |
| 5 | Producer / consumers: 20 messages | 35,421 |  |
| 6 | Random stress: 16 cores x 50 operations | 13,620 |  |
| 7 | Read back every touched word |  | 156 words read |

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
| 116,062 | 3,042 | 372 | 226 | 2,145 | 1,202 |

## Rare race conditions reached

| Forward served from write-back buffer | Stale PUT at directory | Invalidated during upgrade |
|---:|---:|---:|
| 59 | 59 | 189 |

## Raw log

Original file: [cc_4x4_s1.log](cc_4x4_s1.log)

```text
=== NoC cache coherence: 4x4 mesh, 16 L1 sets, seed 1 ===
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
    finished in 13620 cycles
[7] Read back every touched word
    156 words read
--- Statistics ---
    hits=116062 misses=3042 upgrades=372 owned_evictions=226
    invalidations=2145 cache_to_cache=1202
--- Race coverage ---
    forward hit write-back buffer=59 stale PUT at directory=59 INV during upgrade=189
--- checks=118698 errors=0 cycles=140189
TEST PASSED
tb/tb_noc_cc.sv:495: $finish called at 1401895000 (1ps)
```
