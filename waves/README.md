# Waveforms

`coherence.gtkw` is a **settings file for GTKWave**, not the waves themselves. It tells
GTKWave which signals to show and how to display them, so GitHub shows it as text.

The pictures below are the actual waves. They follow memory line `0x1000` in the 4-core
system (**M** = modified, **E** = exclusive, **S** = shared, **I** = invalid).
[Step-by-step explanations are here](../docs/WAVEFORMS.md).

## Overview: state of the line in all four cores

![Overview of the MESI states in all four cores](../docs/waveform_mesi.png)

## Core 0 reads, then writes (I -> E -> M)

![Core 0 read miss followed by a silent upgrade](../docs/wave_read_then_write.png)

## Core 1 reads the line that core 0 modified

![Dirty line forwarded from core 0 to core 1](../docs/wave_read_dirty_line.png)

## Core 3 writes the shared line, so the other copies are invalidated

![Sharers invalidated before core 3 gets write permission](../docs/wave_write_invalidates.png)

## Open the live waves in GTKWave

Run this in the main project folder. The wave data (`tb_noc_cc.vcd`) is created by the
simulation and is not stored in the repository.

```
mkdir -p sim
iverilog -g2012 -s tb_noc_cc -o sim/cc.vvp -c files.f tb/tb_noc_cc.sv
vvp -n sim/cc.vvp +vcd +directed
gtkwave tb_noc_cc.vcd waves/coherence.gtkw
```
