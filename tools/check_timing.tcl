# In Vivado's Tcl console: source tools/check_timing.tcl
# Rebuild current RTL; old routed reports/checkpoints do not validate new sources.
set root [file normalize [file join [file dirname [info script]] ..]]
if {[llength [get_projects -quiet]] == 0} { open_project [file join $root Project.xpr] }
update_compile_order -fileset sources_1
reset_run synth_1
launch_runs impl_1 -to_step route_design -jobs 4
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} { error "Implementation did not complete; inspect the run log." }
open_run impl_1
set report_dir [get_property DIRECTORY [get_runs impl_1]]
report_timing_summary -delay_type min_max -report_unconstrained -max_paths 20 -file [file join $report_dir timing_current.rpt]
report_timing -delay_type max -max_paths 50 -nworst 1 -file [file join $report_dir setup_current.rpt]
set failed_setup [get_timing_paths -quiet -delay_type max -slack_lesser_than 0 -max_paths 1]
set failed_hold [get_timing_paths -quiet -delay_type min -slack_lesser_than 0 -max_paths 1]
if {[llength $failed_setup] || [llength $failed_hold]} {
 error "Timing still fails. Inspect timing_current.rpt and setup_current.rpt in $report_dir before generating a bitstream."
}
puts "Setup and hold checks passed. Review timing_current.rpt for pulse-width and unconstrained paths before generating a bitstream."
