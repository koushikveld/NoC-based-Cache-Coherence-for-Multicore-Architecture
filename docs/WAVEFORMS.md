# Waveforms

GTKWave captures from the directed MESI test on the 2x2 (4-core) system. All of them follow
one memory line, address `0x1000`, whose home directory is in tile 0.

**M** = modified, **E** = exclusive, **S** = shared, **I** = invalid.
Tile 0's response row shows messages from both its cache and its directory.
Pictures 2 to 4 are split into rows that continue from one to the next. A label ending in `+`
is cut short (`INV_A+` is `INV_ACK`). Read data counts only while the response signal is high.

## 1. Overview

![Overview of the MESI states in all four cores](../waves/1_overview.png)

The top rows show the state of the line in each core. Whenever one core holds it in M or E,
every other core is in I.

## 2. Core 0 reads, then writes

![Core 0 read miss followed by a silent upgrade](../waves/2_read_then_write.png)

1. Core 0 misses and sends `GETS` to the directory.
2. No other cache has the line, so the directory replies `DATA_E` and core 0 goes **I -> E**.
3. Core 0 confirms with `UNBLOCK`.
4. Core 0 then writes. It already owns the line, so it goes **E -> M** with no network message.

## 3. Core 1 reads the line that core 0 modified

![Dirty line forwarded from core 0 to core 1](../waves/3_read_dirty_line.png)

1. Core 1 sends `GETS`.
2. The directory knows core 0 owns the line and sends it `FWD_GETS`.
3. Core 0 sends the data straight to core 1 (`DATA_S`) and a copy to memory (`WB_DATA`),
   and goes **M -> S**.
4. Core 1 receives `00001111`, the value core 0 wrote, and goes **I -> S**.

## 4. Core 3 writes the shared line

![Sharers invalidated before core 3 gets write permission](../waves/4_write_invalidates.png)

1. Core 3 sends `GETM`.
2. The directory sends `INV` to both sharers.
3. Cores 0 and 1 go **S -> I** and each reply `INV_ACK`.
4. Only after both replies does the directory send `DATA_M`, and core 3 goes **I -> M**.

## Viewing the live waveforms

`waves/coherence.gtkw` is a settings file that tells GTKWave which signals to show, so GitHub
displays it as text. To see the waves themselves, run this in the project folder:

```
mkdir -p sim
iverilog -g2012 -s tb_noc_cc -o sim/cc.vvp -c files.f tb/tb_noc_cc.sv
vvp -n sim/cc.vvp +vcd +directed
gtkwave tb_noc_cc.vcd waves/coherence.gtkw
```
