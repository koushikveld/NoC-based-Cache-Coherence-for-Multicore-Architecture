# NoC-Based Cache Coherence for Multicore Architecture

A cache-coherent multicore memory system in SystemVerilog. Each core has a private L1
cache. The caches are kept coherent by a distributed MESI directory protocol that runs
over a 2D-mesh network-on-chip. Simulated with Icarus Verilog, waveforms in GTKWave.

Waveforms are kept separately: [pictures](waves) | [step-by-step explanation](docs/WAVEFORMS.md)

## Architecture

```
   core 0         core 1            each tile
     |              |               +--------------------------------+
  +------+       +------+           | L1 cache (MESI, write-back)    |
  |tile 0|=======|tile 1|           | directory + memory slice       |
  +------+       +------+           | router on each virtual network |
     ||             ||              +--------------------------------+
  +------+       +------+
  |tile 2|=======|tile 3|           === : VN0 request, VN1 forward, VN2 response
  +------+       +------+
```

| Block | Details |
|---|---|
| Mesh | 2x2 by default; simulated at 2x1, 2x2, 4x2 and 4x4 |
| Router | 5 ports, XY routing, 4-entry input FIFOs, round-robin arbitration with grant hold |
| Packets | single flit, 156 bits, carries a whole 128-bit cache line |
| L1 cache | direct-mapped, 16 sets x 16 bytes, write-back, write-allocate, 1 outstanding request, 1-entry write-back buffer |
| Directory | full-map sharer vector, blocking, one slice per tile, lines interleaved by address |
| Memory | 64 KB shared, split across the tiles |
| Core operations | load, store, atomic add, atomic swap |

### Protocol

| Event | Messages |
|---|---|
| Read, line uncached | `GETS` -> `DATA_E` -> `UNBLOCK` |
| Read, line shared | `GETS` -> `DATA_S` -> `UNBLOCK` |
| Read, line owned | `GETS` -> `FWD_GETS` to owner -> `DATA_S` to requester and `WB_DATA` to home -> `UNBLOCK` |
| Write, line shared | `GETM` -> `INV` to sharers -> `INV_ACK` -> `DATA_M` -> `UNBLOCK` |
| Write, line owned | `GETM` -> `FWD_GETM` to owner -> `DATA_M` to requester -> `UNBLOCK` |
| Evict M / E | `PUTM` / `PUTE` -> `WB_ACK` |
| Evict S, or write to E | silent |

**Deadlock freedom.** XY routing has no cyclic channel dependency. The three message
classes use separate networks and depend on each other only in the order
request -> forward -> response. Responses are always accepted.

**Races handled.** A forward can reach a line that is being evicted (answered from the
write-back buffer), a `PUT` can reach the directory after ownership moved (acknowledged,
data dropped), and a sharer can be invalidated while its own upgrade is pending.

## Files

```
files.f                 RTL file list
rtl/ccnoc_pkg.sv        types, message and state encodings
rtl/sync_fifo.sv        FIFO
rtl/rr_arbiter.sv       round-robin arbiter
rtl/noc_router.sv       router
rtl/noc_mesh.sv         mesh, one virtual network
rtl/l1_cache.sv         L1 cache controller
rtl/directory.sv        home directory and memory slice
rtl/cc_node.sv          tile
rtl/noc_cc_top.sv       top level
tb/tb_noc_mesh.sv       network testbench
tb/tb_noc_cc.sv         full-system testbench
waves/*.png             waveform pictures
waves/coherence.gtkw    GTKWave signal layout
docs/WAVEFORMS.md            waveforms explained step by step
docs/REGRESSION_RESULTS.md   results as tables
docs/regression_logs/        raw simulation logs
```

## Running

Needs Icarus Verilog 12 and GTKWave. Run from the project folder:

```
mkdir -p sim

# network only
iverilog -g2012 -s tb_noc_mesh -o sim/mesh.vvp -c files.f tb/tb_noc_mesh.sv
vvp -n sim/mesh.vvp

# full system
iverilog -g2012 -s tb_noc_cc -o sim/cc.vvp -c files.f tb/tb_noc_cc.sv
vvp -n sim/cc.vvp +ops=750 +seed=1

# short run with waveforms
vvp -n sim/cc.vvp +vcd +directed
gtkwave tb_noc_cc.vcd waves/coherence.gtkw
```

Icarus prints `sorry: constant selects in always_* processes ...` during compilation.
This is a notice about sensitivity lists, not an error.

- Other sizes: add `-Ptb_noc_cc.MESH_X=4 -Ptb_noc_cc.MESH_Y=4 -Ptb_noc_cc.L1_SETS=16`.
- Fault injection: add one of `-DBUG_INV_IGNORED`, `-DBUG_NO_DOWNGRADE`,
  `-DBUG_NO_ACK_WAIT`, `-DBUG_WB_DATA_LOST`, `-DBUG_STALE_PUT`. The run must then report
  errors.

## Verification

The system testbench checks on every cycle that:

- each load and atomic returns the value held by a golden memory model;
- a line in E or M has no other valid copy;
- a directory grants M only when no other cache still holds the line;
- no request stays pending long enough to indicate deadlock.

It runs directed MESI transitions, an atomic counter, a spin lock, producer/consumer
messaging, random stress on conflicting lines, and a final read-back.

| Regression (Icarus 12) | Runs | Result |
|---|---|---|
| Network, 2x2 / 4x2 / 4x4 | 3 | pass |
| System 2x2, 16 sets | 6 seeds | pass |
| System 2x2, 4 and 64 sets | 4 | pass |
| System 2x1, 4x2, 4x4 | 6 | pass |
| Injected protocol bugs | 5 | all detected |

**[See the full results as tables](docs/REGRESSION_RESULTS.md).** The raw logs are in [`docs/regression_logs`](docs/regression_logs):

- `design/`: the 19 runs of the real design. Each one ends in `TEST PASSED`.
- `fault_injection/`: the 5 runs with a bug injected on purpose. These logs are
  **expected** to contain errors, which show that the testbench detects the bug.

### Unloaded latency (2x2)

Measured by the testbench driver from request to response.

| Access | Cycles |
|---|---|
| Load hit | 3 |
| Load miss, home in the same tile | 10 |
| Load miss, home 1 hop away | 12 |
| Load miss, home 2 hops away | 14 |
| Load miss, line modified in another cache | 14 |
| Store upgrade, one other sharer | 17 |
| Store miss, line exclusive in another cache | 18 |

### Network under random load

500 packets per node, random destinations, receivers ready 75% of the time.

| Mesh | Packets | Average latency | Maximum latency |
|---|---|---|---|
| 2x2 | 2000 | 9.16 | 41 |
| 4x2 | 4000 | 12.85 | 51 |
| 4x4 | 8000 | 16.96 | 94 |

## Limitations

- Verified by simulation only. It has not been synthesised, so there are no area or
  frequency figures.
- The cores are testbench traffic generators, not processors.
- Links are as wide as a full packet; there is no multi-flit wormhole switching.
- Each directory slice handles one transaction at a time.
- The node count must be a power of two, from 2 to 16.
