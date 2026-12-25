# Synchronous FIFO in SystemVerilog

A 16-entry, 8-bit queue for a single clock domain. [RTL](sync_fifo.sv) | [Self-checking testbench](tb.sv)

Two 4-bit pointers wrap naturally after address 15. A 5-bit occupancy counter distinguishes full from empty when the pointers coincide. Active-high synchronous reset flushes the queue without clearing the memory array.

## What happens on a rising edge?

| Initial state | Push only | Pop only | Push and pop |
| --- | --- | --- | --- |
| Empty | Store | Ignore | Store without bypass |
| Partially full | Store | Read | Read and store |
| Full | Ignore | Read | Read oldest byte and replace it |

Sample the registered output only when valid is high. At full occupancy the read and write addresses match, so any replacement RAM must support reading the old value during a write.

## RTL schematic and waveforms

[Zoomable Vivado RTL schematic](results/rtl.pdf) · [Full XSim trace (VCD)](results/trace.vcd)

![Elaborated FIFO storage, counters and control logic](results/rtl.png)

### When the queue fills

![FIFO waveform from 150 to 250 ns](results/full.png)

At 195 ns the FIFO rejects a write while full. At 205 ns it reads D4 and accepts D1 on the same edge. Both pointers advance and occupancy stays at 16.

### When the queue drains

![FIFO waveform from 620 to 720 ns](results/empty.png)

At 675 ns the last byte, F8, is valid even though empty has gone high. The next read at 685 ns leaves F8 on the bus with valid low. The VCD includes interface signals, pointers and occupancy. XSim omits the unpacked memory array.

## Reproduce the simulation

Run in a Vivado command shell from this directory. The script writes trace.vcd in the working directory.

```sh
xvlog -sv sync_fifo.sv tb.sv
xelab tb -debug typical -s fifo
xsim fifo -tclbatch results/trace.tcl
```

Vivado Simulator 2025.2 reported **PASS 1070 cycles**. A SystemVerilog queue tracks expected bytes independently of the RTL pointers. The test checks empty and full boundaries, pointer wraparound, 1,000 randomized transactions and reset during traffic. This is an RTL simulation without synthesis or timing measurements.
