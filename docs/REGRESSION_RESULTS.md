# Regression Results

All results below come from the simulation logs (Icarus Verilog 12). Click a run to open its full log.

## Summary

| Test group | Runs | Result |
|---|---:|---|
| Network on its own | 3 | ✅ 3 of 3 passed |
| Full system, 2 to 16 cores | 16 | ✅ 16 of 16 passed |
| Bugs injected on purpose | 5 | ✅ 5 of 5 detected |

The full-system runs made **173,099 checks** with **0 errors**.

## Network tests

Random packets between all nodes. Every packet must arrive once, at the right node and in order.

| Mesh | Sent | Received | Average latency (cycles) | Maximum latency (cycles) | Errors | Result |
|---|---:|---:|---:|---:|---:|---|
| [2x2](regression_logs/design/mesh_22.log) | 2,000 | 2,000 | 9.16 | 41 | 0 | ✅ Passed |
| [4x2](regression_logs/design/mesh_42.log) | 4,000 | 4,000 | 12.85 | 51 | 0 | ✅ Passed |
| [4x4](regression_logs/design/mesh_44.log) | 8,000 | 8,000 | 16.96 | 94 | 0 | ✅ Passed |

## Full-system tests

Each run covers MESI transitions, an atomic counter, a spin lock, producer/consumer messages and random traffic. The counter must equal cores x 50 and the lock count must equal cores x 15.

| Run | Cores | L1 sets | Checks | Cycles | Counter | Lock count | Errors | Result |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| [2x1, seed 11](regression_logs/design/cc_2x1_s11.log) | 2 | 16 | 2,668 | 26,031 | 100 | 30 | 0 | ✅ Passed |
| [2x1, seed 12](regression_logs/design/cc_2x1_s12.log) | 2 | 16 | 2,675 | 25,784 | 100 | 30 | 0 | ✅ Passed |
| [2x2, seed 7](regression_logs/design/cc_2x2_sets4_s7.log) | 4 | 4 | 4,265 | 28,506 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 8](regression_logs/design/cc_2x2_sets4_s8.log) | 4 | 4 | 4,346 | 28,547 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 1](regression_logs/design/cc_2x2_s1.log) | 4 | 16 | 5,506 | 28,310 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 2](regression_logs/design/cc_2x2_s2.log) | 4 | 16 | 5,539 | 28,633 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 3](regression_logs/design/cc_2x2_s3.log) | 4 | 16 | 5,539 | 29,000 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 4](regression_logs/design/cc_2x2_s4.log) | 4 | 16 | 5,493 | 28,688 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 5](regression_logs/design/cc_2x2_s5.log) | 4 | 16 | 5,551 | 28,973 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 6](regression_logs/design/cc_2x2_s6.log) | 4 | 16 | 5,548 | 28,854 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 9](regression_logs/design/cc_2x2_sets64_s9.log) | 4 | 64 | 4,682 | 22,228 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 10](regression_logs/design/cc_2x2_sets64_s10.log) | 4 | 64 | 4,725 | 22,458 | 200 | 60 | 0 | ✅ Passed |
| [4x2, seed 3](regression_logs/design/cc_4x2_s3.log) | 8 | 16 | 12,212 | 26,443 | 400 | 120 | 0 | ✅ Passed |
| [4x2, seed 4](regression_logs/design/cc_4x2_s4.log) | 8 | 16 | 12,218 | 26,935 | 400 | 120 | 0 | ✅ Passed |
| [4x4, seed 1](regression_logs/design/cc_4x4_s1.log) | 16 | 16 | 46,058 | 43,437 | 800 | 240 | 0 | ✅ Passed |
| [4x4, seed 2](regression_logs/design/cc_4x4_s2.log) | 16 | 16 | 46,074 | 43,744 | 800 | 240 | 0 | ✅ Passed |

### Cache activity

| Run | Hits | Misses | Upgrades | Invalidations | Cache-to-cache transfers |
|---|---:|---:|---:|---:|---:|
| 2x1, 16 sets, seed 11 | 1,211 | 2,013 | 99 | 176 | 360 |
| 2x1, 16 sets, seed 12 | 1,219 | 2,000 | 103 | 191 | 362 |
| 2x2, 4 sets, seed 7 | 1,781 | 3,324 | 134 | 802 | 959 |
| 2x2, 4 sets, seed 8 | 1,781 | 3,322 | 147 | 811 | 916 |
| 2x2, 16 sets, seed 1 | 3,045 | 3,280 | 157 | 873 | 959 |
| 2x2, 16 sets, seed 2 | 3,056 | 3,260 | 160 | 918 | 962 |
| 2x2, 16 sets, seed 3 | 3,063 | 3,287 | 149 | 861 | 938 |
| 2x2, 16 sets, seed 4 | 3,055 | 3,252 | 176 | 931 | 1,001 |
| 2x2, 16 sets, seed 5 | 3,042 | 3,304 | 158 | 853 | 989 |
| 2x2, 16 sets, seed 6 | 3,101 | 3,269 | 141 | 861 | 943 |
| 2x2, 64 sets, seed 9 | 2,967 | 2,312 | 138 | 617 | 695 |
| 2x2, 64 sets, seed 10 | 2,915 | 2,367 | 139 | 668 | 735 |
| 4x2, 16 sets, seed 3 | 10,266 | 2,482 | 205 | 1,262 | 977 |
| 4x2, 16 sets, seed 4 | 10,277 | 2,476 | 205 | 1,224 | 979 |
| 4x4, 16 sets, seed 1 | 43,560 | 2,919 | 357 | 1,998 | 1,228 |
| 4x4, 16 sets, seed 2 | 43,568 | 2,912 | 360 | 1,983 | 1,205 |

### Rare race conditions reached

How often each run hit the difficult timing cases in the protocol.

| Run | Forward served during eviction | Late eviction at directory | Invalidated during upgrade |
|---|---:|---:|---:|
| 2x1, 16 sets, seed 11 | 26 | 26 | 0 |
| 2x1, 16 sets, seed 12 | 24 | 24 | 0 |
| 2x2, 4 sets, seed 7 | 162 | 162 | 4 |
| 2x2, 4 sets, seed 8 | 158 | 158 | 6 |
| 2x2, 16 sets, seed 1 | 88 | 88 | 5 |
| 2x2, 16 sets, seed 2 | 96 | 96 | 3 |
| 2x2, 16 sets, seed 3 | 84 | 84 | 6 |
| 2x2, 16 sets, seed 4 | 107 | 107 | 8 |
| 2x2, 16 sets, seed 5 | 89 | 89 | 6 |
| 2x2, 16 sets, seed 6 | 93 | 93 | 6 |
| 2x2, 64 sets, seed 9 | 73 | 73 | 6 |
| 2x2, 64 sets, seed 10 | 69 | 69 | 4 |
| 4x2, 16 sets, seed 3 | 84 | 84 | 21 |
| 4x2, 16 sets, seed 4 | 74 | 74 | 24 |
| 4x4, 16 sets, seed 1 | 55 | 55 | 143 |
| 4x4, 16 sets, seed 2 | 61 | 61 | 145 |

## Injected-bug tests

Each run uses a design that is **broken on purpose**. Errors are expected here: they show that the testbench catches real bugs.

| Run | Bug added | First error reported | Result |
|---|---|---|---|
| [INV_IGNORED](regression_logs/fault_injection/bug_INV_IGNORED.log) | A cache ignores an invalidation | `ERROR 10820000 GRANT: directory 0 grants M on line 100, core 0 still holds it` | ✅ Detected |
| [NO_ACK_WAIT](regression_logs/fault_injection/bug_NO_ACK_WAIT.log) | Write permission is given before other copies are gone | `ERROR 25010000 GRANT: directory 1 grants M on line 021, core 2 still holds it` | ✅ Detected |
| [NO_DOWNGRADE](regression_logs/fault_injection/bug_NO_DOWNGRADE.log) | An owner keeps its copy as owned after sharing it | `ERROR 10610000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1` | ✅ Detected |
| [STALE_PUT](regression_logs/fault_injection/bug_STALE_PUT.log) | An outdated eviction is treated as current | `ERROR 92500000 GRANT: directory 0 grants M on line 020, core 1 still holds it` | ✅ Detected |
| [WB_DATA_LOST](regression_logs/fault_injection/bug_WB_DATA_LOST.log) | Written-back data never reaches memory | `ERROR 11095000 core 0 op 2 addr 1000: got 00000000 expected 00001111` | ✅ Detected |
