# Regression Logs

Open a run to see its results as tables, with the raw log at the bottom of the page. The **Log** column opens the original simulator output (Icarus Verilog 12).

## Network tests

| Mesh | Sent | Received | Average latency (cycles) | Maximum latency (cycles) | Errors | Result | Log |
|---|---:|---:|---:|---:|---:|---|---|
| [2x2](design/mesh_22.md) | 2,000 | 2,000 | 18.88 | 37 | 0 | ✅ Passed | [log](design/mesh_22.log) |
| [4x2](design/mesh_42.md) | 4,000 | 4,000 | 26.71 | 64 | 0 | ✅ Passed | [log](design/mesh_42.log) |
| [4x4](design/mesh_44.md) | 8,000 | 8,000 | 34.77 | 146 | 0 | ✅ Passed | [log](design/mesh_44.log) |

## Full-system tests

| Run | Cores | Checks | Cycles | Errors | Result | Log |
|---|---:|---:|---:|---:|---|---|
| [2x1, 16 sets, seed 11](design/cc_2x1_s11.md) | 2 | 3,387 | 60,312 | 0 | ✅ Passed | [log](design/cc_2x1_s11.log) |
| [2x1, 16 sets, seed 12](design/cc_2x1_s12.md) | 2 | 3,394 | 60,226 | 0 | ✅ Passed | [log](design/cc_2x1_s12.log) |
| [2x2, 4 sets, seed 7](design/cc_2x2_sets4_s7.md) | 4 | 5,320 | 74,533 | 0 | ✅ Passed | [log](design/cc_2x2_sets4_s7.log) |
| [2x2, 4 sets, seed 8](design/cc_2x2_sets4_s8.md) | 4 | 5,401 | 74,624 | 0 | ✅ Passed | [log](design/cc_2x2_sets4_s8.log) |
| [2x2, 16 sets, seed 1](design/cc_2x2_s1.md) | 4 | 8,605 | 75,227 | 0 | ✅ Passed | [log](design/cc_2x2_s1.log) |
| [2x2, 16 sets, seed 2](design/cc_2x2_s2.md) | 4 | 8,638 | 75,474 | 0 | ✅ Passed | [log](design/cc_2x2_s2.log) |
| [2x2, 16 sets, seed 3](design/cc_2x2_s3.md) | 4 | 8,638 | 76,128 | 0 | ✅ Passed | [log](design/cc_2x2_s3.log) |
| [2x2, 16 sets, seed 4](design/cc_2x2_s4.md) | 4 | 8,592 | 76,488 | 0 | ✅ Passed | [log](design/cc_2x2_s4.log) |
| [2x2, 16 sets, seed 5](design/cc_2x2_s5.md) | 4 | 8,650 | 75,472 | 0 | ✅ Passed | [log](design/cc_2x2_s5.log) |
| [2x2, 16 sets, seed 6](design/cc_2x2_s6.md) | 4 | 8,647 | 75,682 | 0 | ✅ Passed | [log](design/cc_2x2_s6.log) |
| [2x2, 64 sets, seed 9](design/cc_2x2_sets64_s9.md) | 4 | 7,800 | 57,468 | 0 | ✅ Passed | [log](design/cc_2x2_sets64_s9.log) |
| [2x2, 64 sets, seed 10](design/cc_2x2_sets64_s10.md) | 4 | 7,843 | 58,959 | 0 | ✅ Passed | [log](design/cc_2x2_sets64_s10.log) |
| [4x2, 16 sets, seed 3](design/cc_4x2_s3.md) | 8 | 23,101 | 75,131 | 0 | ✅ Passed | [log](design/cc_4x2_s3.log) |
| [4x2, 16 sets, seed 4](design/cc_4x2_s4.md) | 8 | 23,107 | 75,189 | 0 | ✅ Passed | [log](design/cc_4x2_s4.log) |
| [4x4, 16 sets, seed 1](design/cc_4x4_s1.md) | 16 | 118,698 | 140,189 | 0 | ✅ Passed | [log](design/cc_4x4_s1.log) |
| [4x4, 16 sets, seed 2](design/cc_4x4_s2.md) | 16 | 118,714 | 140,905 | 0 | ✅ Passed | [log](design/cc_4x4_s2.log) |

## Injected-bug tests

These designs are **broken on purpose**, so errors are expected: they show that the testbench catches the bug.

| Run | Bug added | First check to fail | Time (ns) | Result | Log |
|---|---|---|---:|---|---|
| [INV_IGNORED](fault_injection/bug_INV_IGNORED.md) | A cache ignores an invalidation | Grant | 11,630 | ✅ Detected | [log](fault_injection/bug_INV_IGNORED.log) |
| [NO_ACK_WAIT](fault_injection/bug_NO_ACK_WAIT.md) | Write permission is given before other copies are gone | Grant | 11,390 | ✅ Detected | [log](fault_injection/bug_NO_ACK_WAIT.log) |
| [NO_DOWNGRADE](fault_injection/bug_NO_DOWNGRADE.md) | An owner keeps its copy as owned after sharing it | Single writer | 11,080 | ✅ Detected | [log](fault_injection/bug_NO_DOWNGRADE.log) |
| [STALE_PUT](fault_injection/bug_STALE_PUT.md) | An outdated eviction is treated as current | Single writer | 216,970 | ✅ Detected | [log](fault_injection/bug_STALE_PUT.log) |
| [WB_DATA_LOST](fault_injection/bug_WB_DATA_LOST.md) | Written-back data never reaches memory | Data value | 12,415 | ✅ Detected | [log](fault_injection/bug_WB_DATA_LOST.log) |
