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

## Reproduce the simulation

Run in a Vivado command shell from this directory.

```sh
xvlog -sv sync_fifo.sv tb.sv
xelab tb -s fifo
xsim fifo -runall
```

Vivado Simulator 2025.2 reported **PASS 1070 cycles**. A SystemVerilog queue tracks expected bytes independently of the RTL pointers. The test checks empty and full boundaries, pointer wraparound, 1,000 randomized transactions and reset during traffic. This is an RTL simulation without synthesis or timing measurements.
