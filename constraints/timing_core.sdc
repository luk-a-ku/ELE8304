# Fichier : timing_core.sdc
# Description: Contraintes temporelles du processeur riscv_core
# -----------------------------------------------------------

# Unités par défaut
set_time_unit -picoseconds
set_load_unit -femtofarads

# Horloge principale (10 ns, comme dans le banc d'essai)
set clk "clk"
create_clock -period 10000 -name $clk [get_ports i_clk]

# Incertitudes sur l'horloge : setup = 100 ps, hold = 30 ps
set_db [get_clocks $clk] .clock_setup_uncertainty 100
set_db [get_clocks $clk] .clock_hold_uncertainty 30

# Reset
set_false_path -from [get_ports i_rstn]

# Mode fonctionnel
set_case_analysis 0 [get_ports {i_scan_en i_test_mode i_tdi}]

# Entrées
set data_inputs [get_ports {i_imem_read* i_dmem_read*}]
set_input_delay 200 -clock [get_clocks $clk] $data_inputs
set_db $data_inputs .external_driver [vfind [vfind / -libcell BUFX20] -libpin Y]

# Sorties
set_output_delay 200 -clock [get_clocks $clk] [all_outputs]
set_db [all_outputs] .external_pin_cap 500