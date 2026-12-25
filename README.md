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

## Vivado synthesis and timing

Vivado 2025.2 ran synthesis, placement and routing out of context for the Artix-7 **xc7a35tcpg236-1**. The [benchmark constraints](reports/benchmark.xdc) use a 10 ns clock on the FIFO clock input (100 MHz). Input and output delays each range from 0 to 1 ns. The reset input is synchronous and has the same constraints as the other data inputs.

| Stage | LUTs | Registers | Block RAM tiles | DSPs | Worst setup slack | Worst hold slack |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Synthesis | 25 | 22 | 0 | 0 | +5.427 ns | −0.432 ns |
| Routing | 21 | 22 | 0 | 0 | +5.187 ns | −0.432 ns |

**Hold timing failed at 36 of 145 endpoints after routing.** All setup checks passed. The worst hold path goes from `din[0]` to the distributed RAM input `mem_reg_0_15_0_5/RAMA/I`. Total hold slack was −7.436 ns. Vivado could not estimate clock delay and skew because the standalone clock has no assigned `HD.CLK_SRC`. Check these paths in the parent design with the real clock buffer and upstream data arrival times before relying on the 100 MHz target.

Vivado used distributed memory, with 8 LUTs counted as memory after synthesis and 6 after routing. These are included in the LUT totals. All 23 routable nets were routed with zero routing errors.

**Scope.** Vivado [warned](reports/implementation_warnings.rpt) that block ports lack fixed partition pin locations. Port delays are estimates and some connectivity checks are limited. These runs exclude board wiring and physical I/O buffers. Recheck timing in the complete FPGA design.

[Read the synthesis log](reports/synthesis.rpt) · [Route status](reports/route_status.rpt) · [Reproduction script](reports/run.tcl)

| Report | After synthesis | After routing |
| --- | --- | --- |
| Utilization | [Resource counts](reports/synth_utilization.rpt) | [Placed resources](reports/routed_utilization.rpt) |
| Static timing | [Estimated paths](reports/synth_timing.rpt) | [Routed paths](reports/routed_timing.rpt) |
| Constraint coverage | [Synthesis checks](reports/synth_checks.rpt) | [Routing checks](reports/routed_checks.rpt) |

To reproduce the reports, run `vivado -mode batch -source /absolute/path/to/reports/run.tcl` from a scratch directory. The script refreshes the timing, utilization, constraint and routing reports beside it. The synthesis transcript and warning list are excerpts from the Vivado log. Local paths and host details have been removed.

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

Vivado Simulator 2025.2 reported **PASS 1070 cycles**. A SystemVerilog queue tracks expected bytes independently of the RTL pointers. The test checks empty and full boundaries, pointer wraparound, 1,000 randomized transactions and reset during traffic. The simulation checks functional behavior. The separate Vivado reports above cover implementation and static timing.
