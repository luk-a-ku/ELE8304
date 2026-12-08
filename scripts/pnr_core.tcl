# pnr_core.tcl
# ELE8304 - Lab 2 - NUM#4 - Placement et routage de riscv_core

set design riscv_core
set net_dir $::env(PNR_NET_DIR)
set report_dir $::env(PNR_REP_DIR)
set save_dir $::env(PNR_SAVE_DIR)
set timing_dir [file join $report_dir timing]

file mkdir $net_dir $report_dir $save_dir $timing_dir

# 1. Initialisation
puts "\n=== 1. Initialisation ==="
set init_lef_file [list \
    [file join $::env(BE_LEF_LIB) gsclib045_tech.lef] \
    [file join $::env(BE_LEF_LIB) gsclib045_macro.lef]]
set init_verilog [file join $::env(SYN_NET_DIR) ${design}.syn.v]
set init_design_settop 1
set init_top_cell $design
set init_gnd_net VSS
set init_pwr_net VDD
set init_mmmc_file [file join $::env(CONST_DIR) mmmc.tcl]

init_design

# 2. Floorplan et alimentations
puts "\n=== 2. Floorplan et alimentations ==="
floorPlan -site CoreSite -r 0.9 0.6 1 1 1 1

globalNetConnect VDD -type pgpin -pin VDD -inst * -override
globalNetConnect VSS -type pgpin -pin VSS -inst * -override
globalNetConnect VDD -type tiehi -inst * -override
globalNetConnect VSS -type tielo -inst * -override

addStripe -nets VDD -layer Metal1 -direction vertical -width 0.6 \
    -number_of_sets 1 -start_from left -start_offset -0.8
addStripe -nets VSS -layer Metal1 -direction vertical -width 0.6 \
    -number_of_sets 1 -start_from right -start_offset -0.8

sroute -nets {VDD VSS} -connect {corePin floatingStripe}

# 3. Broches d'entree et de sortie
puts "\n=== 3. Broches d'entree et de sortie ==="
set top_pins {i_clk i_rstn i_scan_en i_test_mode i_tdi o_tdo}
set left_pins {o_imem_en}
set right_pins {}
set bottom_pins {o_dmem_en o_dmem_we}

for {set bit 0} {$bit < 9} {incr bit} {
    lappend left_pins [format {o_imem_addr[%d]} $bit]
    lappend bottom_pins [format {o_dmem_addr[%d]} $bit]
}

for {set bit 0} {$bit < 32} {incr bit} {
    lappend left_pins [format {i_imem_read[%d]} $bit]
    lappend right_pins [format {i_dmem_read[%d]} $bit]
    lappend bottom_pins [format {o_dmem_write[%d]} $bit]
}

setPinAssignMode -pinEditInBatch true

editPin -pin $top_pins -edge 1 -layer 4 -spreadType SIDE \
    -offsetEnd 2 -offsetStart 2 -spreadDirection clockwise \
    -pinWidth 0.08 -pinDepth 0.335 -fixOverlap 1

editPin -pin $left_pins -edge 0 -layer 3 -spreadType SIDE \
    -offsetEnd 2 -offsetStart 2 -spreadDirection clockwise \
    -pinWidth 0.08 -pinDepth 0.335 -fixOverlap 1

editPin -pin $right_pins -edge 2 -layer 3 -spreadType SIDE \
    -offsetEnd 2 -offsetStart 2 -spreadDirection clockwise \
    -pinWidth 0.08 -pinDepth 0.335 -fixOverlap 1

editPin -pin $bottom_pins -edge 3 -layer 4 -spreadType SIDE \
    -offsetEnd 2 -offsetStart 2 -spreadDirection counterclockwise \
    -pinWidth 0.08 -pinDepth 0.335 -fixOverlap 1

setPinAssignMode -pinEditInBatch false

# 4. Analyse pre-placement et placement de la version de base
puts "\n=== 4. Analyse pre-placement et placement ==="
timeDesign -prePlace -outDir $timing_dir

setDesignMode -process 45 -flowEffort standard
setPlaceMode -timingDriven true \
    -place_global_cong_effort auto \
    -place_global_reorder_scan false
deleteAllScanCells
place_opt_design

# 5. Synthese de l'arbre d'horloge
puts "\n=== 5. Synthese de l'arbre d'horloge ==="
set_ccopt_property buffer_cells \
    {CLKBUFX20 CLKBUFX16 CLKBUFX12 CLKBUFX8 CLKBUFX6 CLKBUFX4 CLKBUFX3 CLKBUFX2}
set_ccopt_property inverter_cells \
    {CLKINVX20 CLKINVX6 CLKINVX8 CLKINVX16 CLKINVX12 CLKINVX4 CLKINVX3 CLKINVX2 CLKINVX1}
set_ccopt_property use_inverters true
set_ccopt_property clock_gating_cells TLATNTSCA*

clock_opt_design
optDesign -postCTS

timeDesign -postCTS -outDir $timing_dir
timeDesign -hold -postCTS -outDir $timing_dir

# 6. Routage
puts "\n=== 6. Routage ==="
addFiller -cell FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1 -prefix FILLER

setNanoRouteMode -quiet -routeWithTimingDriven true
setNanoRouteMode -routeWithSIDriven true
routeDesign -globalDetail

# 7. Extraction RC et optimisation post-routage
puts "\n=== 7. Extraction RC et optimisation post-routage ==="
setExtractRCMode -engine postRoute
extractRC

setAnalysisMode -analysisType onChipVariation
setAnalysisMode -cppr both
optDesign -postRoute -setup -hold -outDir [file join $::env(PNR_DIR) opt]

# 8. Verifications et rapports
puts "\n=== 8. DRC, connectivite et STA ==="
set_verify_drc_mode -report [file join $report_dir ${design}.drc.rpt]
verify_drc
verifyConnectivity -type all -report [file join $report_dir ${design}.con.rpt]

timeDesign -postRoute -outDir [file join $timing_dir post_route_setup]
timeDesign -hold -postRoute -outDir [file join $timing_dir post_route_hold]
report_timing > [file join $report_dir ${design}.tim.rpt]

# 9. Sauvegarde et fichiers pour Questa
puts "\n=== 9. Sauvegarde et exports ==="
saveDesign [file join $save_dir ${design}.enc]
saveNetlist [file join $net_dir ${design}.pnr.v]
write_sdf -version 2.1 -target_application verilog -interconn noport \
    [file join $net_dir ${design}.pnr.sdf]

puts "\n=== Fin du flot Innovus pour $design ==="