#==========================================================
# ELE8304 - LAB 2
# Synthese logique du processeur RISC-V avec Cadence Genus
# Technologie : GPDK045 (45 nm)
#==========================================================

# 1. Configuration des chemins
set DESIGN riscv_core
set ROOT [file normalize [file join [file dirname [info script]] ..]]

set SRC_DIR     [file join $ROOT sources]
set CONST_DIR   [file join $ROOT constraints]
set SYN_DIR     [file join $ROOT implementation syn]
set NET_DIR     [file join $SYN_DIR base_netlist]
set REPORT_DIR  [file join $SYN_DIR base_reports]

file mkdir $NET_DIR
file mkdir $REPORT_DIR

# 2. Verification de la bibliotheque
if {![info exists ::env(FE_TIM_LIB)]} {
    error "FE_TIM_LIB n'est pas defini. Charger setup.csh avant Genus."
}

set fast_lib [file join $::env(FE_TIM_LIB) fast_vdd1v0_basicCells.lib]
set slow_lib [file join $::env(FE_TIM_LIB) slow_vdd1v0_basicCells.lib]

if {![file readable $fast_lib] || ![file readable $slow_lib]} {
    error "Impossible de trouver les bibliotheques temporelles."
}

# 3. Lecture des bibliotheques
read_libs -max_libs $slow_lib -min_libs $fast_lib

# 4. Configuration VHDL
set_db hdl_vhdl_read_version 2008
set_db init_hdl_search_path $SRC_DIR

# 5. Lecture des sources VHDL
puts "\n=== Lecture des sources VHDL ==="

read_hdl -vhdl [list \
    riscv_pkg.vhd \
    riscv_adder.vhd \
    riscv_pc.vhd \
    riscv_rf.vhd \
    riscv_alu.vhd \
    riscv_eswp.vhd \
    riscv_core.vhd \
]

# 6. Elaboration
puts "\n=== Elaboration du processeur ==="
elaborate $DESIGN

check_design -unresolved

# 7. Lecture des contraintes temporelles
puts "\n=== Lecture des contraintes SDC ==="

set SDC_FILE [file join $CONST_DIR timing_core.sdc]

if {![file readable $SDC_FILE]} {
    error "Fichier timing_core.sdc introuvable."
}

read_sdc $SDC_FILE

# 8. Synthese generique
puts "\n=== 1. Synthese generique ==="
syn_generic

# 9. Mapping vers les cellules standard
puts "\n=== 2. Mapping technologique ==="
syn_map

# 10. Optimisation
puts "\n=== 3. Optimisation ==="
syn_opt

# 11. Exportation de la netlist finale
puts "\n=== Exportation de la netlist ==="

set NETLIST [file join $NET_DIR ${DESIGN}.syn.v]
write_hdl > $NETLIST

# 12. Generation du fichier SDF
puts "\n=== Generation du fichier SDF ==="

set SDF_FILE [file join $NET_DIR ${DESIGN}.syn.sdf]
write_sdf -design $DESIGN $SDF_FILE

# 13. Rapports de synthese
puts "\n=== Generation des rapports ==="

redirect -file [file join $REPORT_DIR ${DESIGN}.syn.area.rpt] {
    report_area
}

redirect -file [file join $REPORT_DIR ${DESIGN}.syn.qor.rpt] {
    report_qor
}

redirect -file [file join $REPORT_DIR ${DESIGN}.syn.timing.rpt] {
    report_timing -max_paths 5
}


# 14. Resume
puts "\n=========================================="
puts "Synthese Genus terminee."
puts "Netlist : $NETLIST"
puts "SDF     : $SDF_FILE"
puts "Rapports: $REPORT_DIR"
puts "=========================================="
