set root [file normalize [file dirname [info script]]]
create_project pixel_arcade_v7 [file join $root vivado_pixel_arcade_v7] -part xc7a100tcsg324-1 -force
set_property target_language Verilog [current_project]
set rtl [file join $root Project.srcs sources_1 new]
add_files -norecurse [concat [glob -directory $rtl *.v] [glob -directory [file join $rtl games] *.v] [glob -directory [file join $rtl games] *.sv]]
add_files -fileset constrs_1 [file join $root constraints nexys4_ddr_arcade.xdc]
add_files -fileset sim_1 [concat [glob -directory [file join $root Project.sim] *.v] [glob -directory [file join $root Project.sim] *.sv]]
set_property top arcade_top [get_filesets sources_1]
set_property top tb_gameplay [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "Pixel Arcade V7 created. Run simulations and check implementation timing."
