set lef /OpenROAD-flow-scripts/flow/platforms/nangate45/lef
read_lef $lef/NangateOpenCellLibrary.tech.lef
read_lef $lef/NangateOpenCellLibrary.macro.mod.lef
read_liberty $::env(LIB)
read_verilog mapped.v
link_design dot8
# Virtual clock for a combinational input-to-output path, times in ns.
create_clock -name interface -period 4
set_input_delay -clock interface 0.8 [all_inputs]
set_output_delay -clock interface 0.8 [all_outputs]
set_input_transition 0.05 [all_inputs]
set_load 5 [all_outputs]
report_units
check_setup -verbose
report_checks -path_delay max -fields {slew cap input} -digits 4
report_worst_slack -max -digits 4
