# Run from a scratch directory with vivado -mode batch -source <path>/run.tcl
set dest [file dirname [file normalize [info script]]]
read_verilog -sv [list [file join $dest .. sync_fifo.sv]]
read_xdc [list [file join $dest benchmark.xdc]]
synth_design -top sync_fifo -part xc7a35tcpg236-1 -mode out_of_context
proc reports {stage} {
    global dest
    report_utilization -file [file join $dest ${stage}_utilization.rpt]
    report_timing_summary -delay_type min_max -report_unconstrained -max_paths 3 -file [file join $dest ${stage}_timing.rpt]
    check_timing -verbose -file [file join $dest ${stage}_checks.rpt]
}
reports synth
opt_design
place_design
route_design
reports routed
report_route_status -file [file join $dest route_status.rpt]
exit
