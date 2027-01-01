# Physical recheck of the mapped finalist, same IO contract and Liberty.
source /src/docker/lab/stream.tcl
set platform [file dirname $lef]
initialize_floorplan -utilization 35 -aspect_ratio 1 -core_space 5 \
  -site FreePDK45_38x28_10R_NP_162NW_34O
source $platform/make_tracks.tcl
source $platform/setRC.tcl
set ::env(MIN_ROUTING_LAYER) metal2
set ::env(MIN_CLK_ROUTING_LAYER) metal4
set ::env(MAX_ROUTING_LAYER) metal10
source $platform/fastroute.tcl
place_pins -hor_layers metal3 -ver_layers metal4
global_placement -density 0.48
estimate_parasitics -placement
repair_design
detailed_placement
clock_tree_synthesis -buf_list {BUF_X2 BUF_X4 BUF_X8} -root_buf BUF_X8
set_propagated_clock [all_clocks]
detailed_placement
estimate_parasitics -placement
if {[info exists ::env(VEYK_GRAPH)] && [info exists ::env(REPAIR_PASSES)]} {
  repair_timing -max_passes $::env(REPAIR_PASSES) -max_iterations $::env(REPAIR_PASSES) -skip_last_gasp
} else {
  repair_timing
}
detailed_placement
check_placement
global_route
detailed_route -output_drc drc.rpt
define_process_corner -ext_model_index 0 X
extract_parasitics -ext_model_file $platform/rcx_patterns.rules
write_spef routed.spef
read_spef routed.spef
puts "ROUTED_TIMING"
report_design_area
report_checks -path_delay max -digits 4
report_worst_slack -max -digits 4
report_worst_slack -min -digits 4
if {[info exists ::env(VEYK_PATHS)] && $::env(VEYK_PATHS) eq "1"} {
  report_checks -path_delay max -group_path_count 32 -endpoint_path_count 1 \
    -sort_by_slack -format full -digits 4 > paths.rpt
}
