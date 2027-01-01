set lef /OpenROAD-flow-scripts/flow/platforms/nangate45/lef
read_lef $lef/NangateOpenCellLibrary.tech.lef
read_lef $lef/NangateOpenCellLibrary.macro.mod.lef
read_liberty $::env(LIB)
read_verilog mapped.v
if {[info exists ::env(VEYK_GRAPH)]} {
  link_design veyk_pipe
} else {
  link_design dot8
}
create_clock -name core -period $::env(PERIOD) [get_ports clk]
set_input_delay -clock core 0.8 [all_inputs -no_clock]
set_output_delay -clock core 0.8 [all_outputs]
set_input_transition 0.05 [all_inputs -no_clock]
set_load 5 [all_outputs]
report_units
check_setup -verbose
report_checks -path_delay max -fields {slew cap input} -digits 4
report_worst_slack -max -digits 4
