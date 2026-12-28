# Regression Results

All results below come from the simulation logs (Icarus Verilog 12). Click a run to open its results as tables, with the full log at the bottom of the page.

## Summary

| Test group | Runs | Result |
|---|---:|---|
| Network on its own | 3 | ✅ 3 of 3 passed |
| Full system, 2 to 16 cores | 16 | ✅ 16 of 16 passed |
| Bugs injected on purpose | 5 | ✅ 5 of 5 detected |

The full-system runs made **368,535 checks** with **0 errors**.

## Network tests

Random packets between all nodes. Every packet must arrive once, at the right node and in order.

| Mesh | Sent | Received | Average latency (cycles) | Maximum latency (cycles) | Errors | Result |
|---|---:|---:|---:|---:|---:|---|
| [2x2](regression_logs/design/mesh_22.md) | 2,000 | 2,000 | 18.88 | 37 | 0 | ✅ Passed |
| [4x2](regression_logs/design/mesh_42.md) | 4,000 | 4,000 | 26.71 | 64 | 0 | ✅ Passed |
| [4x4](regression_logs/design/mesh_44.md) | 8,000 | 8,000 | 34.77 | 146 | 0 | ✅ Passed |

## Full-system tests

Each run covers MESI transitions, an atomic counter, a spin lock, producer/consumer messages and random traffic. The counter must equal cores x 50 and the lock count must equal cores x 15.

| Run | Cores | L1 sets | Checks | Cycles | Counter | Lock count | Errors | Result |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| [2x1, seed 11](regression_logs/design/cc_2x1_s11.md) | 2 | 16 | 3,387 | 60,312 | 100 | 30 | 0 | ✅ Passed |
| [2x1, seed 12](regression_logs/design/cc_2x1_s12.md) | 2 | 16 | 3,394 | 60,226 | 100 | 30 | 0 | ✅ Passed |
| [2x2, seed 7](regression_logs/design/cc_2x2_sets4_s7.md) | 4 | 4 | 5,320 | 74,533 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 8](regression_logs/design/cc_2x2_sets4_s8.md) | 4 | 4 | 5,401 | 74,624 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 1](regression_logs/design/cc_2x2_s1.md) | 4 | 16 | 8,605 | 75,227 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 2](regression_logs/design/cc_2x2_s2.md) | 4 | 16 | 8,638 | 75,474 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 3](regression_logs/design/cc_2x2_s3.md) | 4 | 16 | 8,638 | 76,128 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 4](regression_logs/design/cc_2x2_s4.md) | 4 | 16 | 8,592 | 76,488 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 5](regression_logs/design/cc_2x2_s5.md) | 4 | 16 | 8,650 | 75,472 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 6](regression_logs/design/cc_2x2_s6.md) | 4 | 16 | 8,647 | 75,682 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 9](regression_logs/design/cc_2x2_sets64_s9.md) | 4 | 64 | 7,800 | 57,468 | 200 | 60 | 0 | ✅ Passed |
| [2x2, seed 10](regression_logs/design/cc_2x2_sets64_s10.md) | 4 | 64 | 7,843 | 58,959 | 200 | 60 | 0 | ✅ Passed |
| [4x2, seed 3](regression_logs/design/cc_4x2_s3.md) | 8 | 16 | 23,101 | 75,131 | 400 | 120 | 0 | ✅ Passed |
| [4x2, seed 4](regression_logs/design/cc_4x2_s4.md) | 8 | 16 | 23,107 | 75,189 | 400 | 120 | 0 | ✅ Passed |
| [4x4, seed 1](regression_logs/design/cc_4x4_s1.md) | 16 | 16 | 118,698 | 140,189 | 800 | 240 | 0 | ✅ Passed |
| [4x4, seed 2](regression_logs/design/cc_4x4_s2.md) | 16 | 16 | 118,714 | 140,905 | 800 | 240 | 0 | ✅ Passed |

### Cache activity

| Run | Hits | Misses | Upgrades | Invalidations | Cache-to-cache transfers |
|---|---:|---:|---:|---:|---:|
| 2x1, 16 sets, seed 11 | 1,932 | 2,006 | 104 | 177 | 367 |
| 2x1, 16 sets, seed 12 | 1,943 | 1,996 | 102 | 191 | 373 |
| 2x2, 4 sets, seed 7 | 2,862 | 3,299 | 133 | 802 | 946 |
| 2x2, 4 sets, seed 8 | 2,859 | 3,303 | 143 | 758 | 940 |
| 2x2, 16 sets, seed 1 | 6,195 | 3,233 | 153 | 880 | 980 |
| 2x2, 16 sets, seed 2 | 6,198 | 3,221 | 156 | 893 | 943 |
| 2x2, 16 sets, seed 3 | 6,191 | 3,256 | 151 | 859 | 966 |
| 2x2, 16 sets, seed 4 | 6,196 | 3,227 | 159 | 883 | 976 |
| 2x2, 16 sets, seed 5 | 6,184 | 3,274 | 145 | 841 | 972 |
| 2x2, 16 sets, seed 6 | 6,217 | 3,249 | 144 | 855 | 961 |
| 2x2, 64 sets, seed 9 | 6,123 | 2,286 | 126 | 642 | 681 |
| 2x2, 64 sets, seed 10 | 6,059 | 2,348 | 132 | 681 | 742 |
| 4x2, 16 sets, seed 3 | 21,200 | 2,435 | 207 | 1,189 | 988 |
| 4x2, 16 sets, seed 4 | 21,207 | 2,432 | 208 | 1,173 | 986 |
| 4x4, 16 sets, seed 1 | 116,062 | 3,042 | 372 | 2,145 | 1,202 |
| 4x4, 16 sets, seed 2 | 116,066 | 3,037 | 377 | 2,113 | 1,199 |

### Rare race conditions reached

How often each run hit the difficult timing cases in the protocol.

| Run | Forward served during eviction | Late eviction at directory | Invalidated during upgrade |
|---|---:|---:|---:|
| 2x1, 16 sets, seed 11 | 33 | 33 | 0 |
| 2x1, 16 sets, seed 12 | 42 | 42 | 0 |
| 2x2, 4 sets, seed 7 | 184 | 184 | 19 |
| 2x2, 4 sets, seed 8 | 204 | 204 | 19 |
| 2x2, 16 sets, seed 1 | 133 | 133 | 19 |
| 2x2, 16 sets, seed 2 | 128 | 128 | 19 |
| 2x2, 16 sets, seed 3 | 135 | 135 | 19 |
| 2x2, 16 sets, seed 4 | 136 | 136 | 21 |
| 2x2, 16 sets, seed 5 | 123 | 123 | 23 |
| 2x2, 16 sets, seed 6 | 136 | 136 | 21 |
| 2x2, 64 sets, seed 9 | 85 | 85 | 19 |
| 2x2, 64 sets, seed 10 | 91 | 91 | 20 |
| 4x2, 16 sets, seed 3 | 102 | 102 | 77 |
| 4x2, 16 sets, seed 4 | 98 | 98 | 75 |
| 4x4, 16 sets, seed 1 | 59 | 59 | 189 |
| 4x4, 16 sets, seed 2 | 62 | 62 | 194 |

## Injected-bug tests

Each run uses a design that is **broken on purpose**. Errors are expected here: they show that the testbench catches real bugs.

| Run | Bug added | First error reported | Result |
|---|---|---|---|
| [INV_IGNORED](regression_logs/fault_injection/bug_INV_IGNORED.md) | A cache ignores an invalidation | `ERROR 11630000 GRANT: directory 0 grants M on line 100, core 0 still holds it` | ✅ Detected |
| [NO_ACK_WAIT](regression_logs/fault_injection/bug_NO_ACK_WAIT.md) | Write permission is given before other copies are gone | `ERROR 11390000 GRANT: directory 0 grants M on line 100, core 0 still holds it` | ✅ Detected |
| [NO_DOWNGRADE](regression_logs/fault_injection/bug_NO_DOWNGRADE.md) | An owner keeps its copy as owned after sharing it | `ERROR 11080000 SWMR: set 0 tag 10 core 0 state 3, core 1 state 1` | ✅ Detected |
| [STALE_PUT](regression_logs/fault_injection/bug_STALE_PUT.md) | An outdated eviction is treated as current | `ERROR 216970000 SWMR: set 1 tag 05 core 0 state 2, core 1 state 3` | ✅ Detected |
| [WB_DATA_LOST](regression_logs/fault_injection/bug_WB_DATA_LOST.md) | Written-back data never reaches memory | `ERROR 12415000 core 0 op 2 addr 1000: got 00000000 expected 00001111` | ✅ Detected |
