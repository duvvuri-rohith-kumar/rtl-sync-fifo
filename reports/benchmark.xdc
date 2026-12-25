# Benchmark constraints in ns. No board or package delays are modeled.
create_clock -name reference -period 10.000 [get_ports clk]
set inputs [get_ports {reset push pop din[*]}]
set_input_delay -clock reference -max 1.000 $inputs
set_input_delay -clock reference -min 0.000 $inputs
set_output_delay -clock reference -max 1.000 [all_outputs]
set_output_delay -clock reference -min 0.000 [all_outputs]

# Physical assumptions for this standalone benchmark only.
set_property IOSTANDARD LVCMOS18 [get_ports *]
set_property IOB TRUE [all_outputs]
set_property SLEW FAST [all_outputs]
