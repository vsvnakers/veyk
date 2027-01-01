set p /OpenROAD-flow-scripts/flow/platforms/ihp-sg13g2
read_lef $p/lef/sg13g2_tech.lef
read_lef $p/lef/sg13g2_stdcell.lef
read_liberty $::env(LIB)
if {[info exists ::env(MEASURE)]} {
  read_verilog routed.v
} else {
  read_verilog mapped.v
}
link_design veyk_pipe
create_clock -name core -period 8 [get_ports clk]
set_input_delay -clock core -max 1 [all_inputs -no_clock]
set_input_delay -clock core -min 0.5 [all_inputs -no_clock]
set_output_delay -clock core -max 1 [all_outputs]
set_output_delay -clock core -min -0.1 [all_outputs]
set_input_transition 0.10 [all_inputs -no_clock]
set_load 0.01 [all_outputs]
if {[info exists ::env(MEASURE)]} {
  set_propagated_clock [all_clocks]
  if {[info exists ::env(VEYK_RC)]} {
    read_spef $::env(VEYK_RC).spef
  } else {
    read_spef routed.spef
  }
  check_setup -verbose
  report_units
  report_design_area
  report_checks -path_delay max -group_path_count 8 -endpoint_path_count 1 -digits 5
  report_checks -path_delay min -digits 5
  report_worst_slack -max -digits 5
  report_worst_slack -min -digits 5
  report_clock_min_period -include_port_paths
  if {[info exists ::env(VEYK_VCD)] && $::env(VEYK_VCD) eq "1"} {
    read_vcd -scope tb/dut trace.vcd
    report_activity_annotation
  } else {
    set_power_activity -input -activity 0.10 -duty 0.50
    set_power_activity -input_ports [get_ports rst] -activity 0 -duty 0
  }
  report_power -digits 8
  exit
}
set util 32
set density 0.48
if {[info exists ::env(COMPACT)] && $::env(COMPACT) eq "1"} {
  set util 40
  set density 0.55
}
initialize_floorplan -utilization $util -aspect_ratio 1 -core_space 10 -site CoreSite
source $p/make_tracks.tcl
source $p/setRC.tcl
set ::env(MIN_ROUTING_LAYER) Metal2
set ::env(MAX_ROUTING_LAYER) Metal5
source $p/fastroute.tcl
place_pins -hor_layers Metal3 -ver_layers Metal4
global_placement -density $density
estimate_parasitics -placement
repair_design
detailed_placement
clock_tree_synthesis -buf_list {sg13g2_buf_4 sg13g2_buf_8 sg13g2_buf_16} -root_buf sg13g2_buf_8
set_propagated_clock [all_clocks]
detailed_placement
estimate_parasitics -placement
repair_timing -hold_margin 0.12 -max_passes 2 -max_iterations 2 -skip_last_gasp
detailed_placement
check_placement
global_route
detailed_route -output_drc drc.rpt
define_process_corner -ext_model_index 0 X
extract_parasitics -ext_model_file $p/rcx_patterns.rules
write_spef routed.spef
write_verilog routed.v
report_design_area
