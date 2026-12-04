# In Vivado: source tools/run_dodge.tcl
set root [file normalize [file join [file dirname [info script]] ..]]
if {[llength [get_projects -quiet]] == 0} { open_project [file join $root Project.xpr] }
foreach name {tb_dodge_pixels.v tb_dodge_video.v} {
 set path [file join $root Project.sim $name]
 if {[llength [get_files -quiet $path]] == 0} { add_files -fileset sim_1 -norecurse $path }
}
set saved_top [get_property top [get_filesets sim_1]]
foreach top {tb_dodge_tracking tb_dodge_pixels tb_dodge_video} {
 set_property top $top [get_filesets sim_1]
 update_compile_order -fileset sim_1
 launch_simulation -mode behavioral
 run all
 close_sim
}
set_property top $saved_top [get_filesets sim_1]
update_compile_order -fileset sim_1
