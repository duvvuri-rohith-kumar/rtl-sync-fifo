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

**100 MHz benchmark passed after routing.** Vivado 2025.2 reported zero failing setup and hold endpoints out of 145, and all 37 pulse-width checks passed. All 72 routable nets were fully routed on the Artix-7 xc7a35tcpg236-1.

| Stage | Slice LUTs | Flip-flops | Worst setup slack | Worst hold slack | Failing hold endpoints |
| --- | ---: | ---: | ---: | ---: | ---: |
| Synthesis estimate | 30 | 24 | +3.889 ns | -1.236 ns | 70 |
| Routed implementation | 42 | 24 | +1.700 ns | +0.036 ns | 0 |

The routed design uses 13 slice and 11 I/O flip-flops. Six LUTs implement distributed memory. No block RAM or DSP blocks are used.

### How the hold violations were resolved

The [previous out-of-context run](https://github.com/duvvuri-rohith-kumar/rtl-sync-fifo/blob/0851bf06be8b6937d68e46d8fa4a6f032ce88bbd/reports/routed_timing.rpt) reported 36 failing hold endpoints and -0.432 ns worst hold slack. Its port routes and clock source were incomplete. This run uses the FIFO as the FPGA top level so Vivado can place the I/O buffers and route the clock through a BUFG.

- The [timing budget](reports/benchmark.xdc) remains 10 ns with 0 ns minimum and 1 ns maximum input and output delays. No timing exceptions were added.
- The FIFO registers full and empty from the next occupancy value. Internal control uses the current count. This allows all 11 output bits to use I/O registers without introducing another cycle of latency.
- [Physical hold optimization](reports/hold_optimization.rpt) inserted 15 buffers. The final [timing report](reports/routed_timing.rpt) shows the tightest hold path from tail_reg[0] to a distributed RAM write-address input. The remaining margin is 36 ps.

**Hardware scope.** This standalone benchmark uses automatically placed pins, LVCMOS18 and FAST output slew. See the [I/O placement](reports/io.rpt) and [clock resources](reports/clocks.rpt). Before using a board, assign its actual pins, bank voltages, I/O standards and interface timing, then repeat implementation. No board bitstream was generated.

[Read the synthesis log](reports/synthesis.rpt) · [Route status](reports/route_status.rpt) · [Reproduction script](reports/run.tcl)

| Report | After synthesis | After routing |
| --- | --- | --- |
| Utilization | [Resource counts](reports/synth_utilization.rpt) | [Placed resources](reports/routed_utilization.rpt) |
| Static timing | [Estimated paths](reports/synth_timing.rpt) | [Routed paths](reports/routed_timing.rpt) |
| Constraint coverage | [Synthesis checks](reports/synth_checks.rpt) | [Routing checks](reports/routed_checks.rpt) |

To reproduce the reports, run `vivado -mode batch -source /absolute/path/to/reports/run.tcl` from a scratch directory. The script refreshes the timing, utilization, constraint and routing reports beside it. The synthesis transcript, optimization summary and [warning list](reports/implementation_warnings.rpt) are excerpts from the Vivado log. Local paths and host details have been removed.

Run `python reports/check_timing.py` from the repository root to check routed slack, endpoint coverage and routing status. The checker exits with a nonzero status on failure.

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

Vivado Simulator 2025.2 reported **PASS 1070 cycles**. All 14 signals in the original trace matched the revised design at every recorded transition. A SystemVerilog queue tracks expected bytes independently of the RTL pointers. The test checks empty and full boundaries, pointer wraparound, 1,000 randomized transactions and reset during traffic. The simulation checks functional behavior. The separate Vivado reports above cover implementation and static timing.
