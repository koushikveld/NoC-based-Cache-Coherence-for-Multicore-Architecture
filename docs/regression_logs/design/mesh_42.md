# Network test: 4x2 mesh

**Result:** ✅ Passed

| Measurement | Value |
|---|---:|
| Packets sent | 4,000 |
| Packets received | 4,000 |
| Average latency (cycles) | 26.71 |
| Maximum latency (cycles) | 64 |
| Total cycles | 1,199 |
| Errors | 0 |

## Raw log

Original file: [mesh_42.log](mesh_42.log)

```text
MESH 4x2: sent=4000 received=4000 cycles=1199 avg_latency=26.71 max_latency=64 errors=0
TEST PASSED
tb/tb_noc_mesh.sv:97: $finish called at 12025000 (1ps)
```
