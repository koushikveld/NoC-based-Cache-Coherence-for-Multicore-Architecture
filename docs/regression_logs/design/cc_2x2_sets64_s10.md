# Full-system test: 2x2 mesh, 64 L1 sets, seed 10

**Result:** ✅ Passed

## Run

| Mesh | Cores | L1 sets | Seed | Checks | Errors | Cycles |
|---|---:|---:|---:|---:|---:|---:|
| 2x2 | 4 | 64 | 10 | 7,843 | 0 | 58,959 |

## Test phases

| # | Phase | Cycles | Outcome |
|---:|---|---:|---|
| 1 | Directed MESI transitions |  | 0 errors so far |
| 2 | Unloaded latency, request to response |  |  |
| 3 | Atomic counter: 4 cores x 50 increments | 1,953 | counter = 200 (expected 200) |
| 4 | Spin lock: 4 cores x 15 critical sections | 5,865 | protected count = 60 (expected 60) |
| 5 | Producer / consumers: 20 messages | 10,645 |  |
| 6 | Random stress: 4 cores x 500 operations | 30,489 |  |
| 7 | Read back every touched word |  | 220 words read |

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
| 6,059 | 2,348 | 132 | 1,015 | 681 | 742 |

## Rare race conditions reached

| Forward served from write-back buffer | Stale PUT at directory | Invalidated during upgrade |
|---:|---:|---:|
| 91 | 91 | 20 |

## Raw log

Original file: [cc_2x2_sets64_s10.log](cc_2x2_sets64_s10.log)

```text
=== NoC cache coherence: 2x2 mesh, 64 L1 sets, seed 10 ===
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
    finished in 1953 cycles
    counter = 200
[4] Spin lock: 4 cores x 15 critical sections
    finished in 5865 cycles
    protected count = 60
[5] Producer / consumers: 20 messages
    finished in 10645 cycles
[6] Random stress: 4 cores x 500 operations
    finished in 30489 cycles
[7] Read back every touched word
    220 words read
--- Statistics ---
    hits=6059 misses=2348 upgrades=132 owned_evictions=1015
    invalidations=681 cache_to_cache=742
--- Race coverage ---
    forward hit write-back buffer=91 stale PUT at directory=91 INV during upgrade=20
--- checks=7843 errors=0 cycles=58959
TEST PASSED
tb/tb_noc_cc.sv:495: $finish called at 589595000 (1ps)
```
