# NUM#4 - Placement des broches de riscv_core

# Haut : horloge, reset et broches de test
set top_pins {i_clk i_rstn i_scan_en i_test_mode i_tdi o_tdo}

# Gauche : mémoire d'instructions
set left_pins {o_imem_en}

# Droite : lecture de la mémoire de données
set right_pins {}

# Bas : adresse et écriture de la mémoire de données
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
    -pinWidth 0.06 -pinDepth 0.335 -fixOverlap 1

editPin -pin $left_pins -edge 0 -layer 3 -spreadType SIDE \
    -offsetEnd 2 -offsetStart 2 -spreadDirection clockwise \
    -pinWidth 0.06 -pinDepth 0.335 -fixOverlap 1

editPin -pin $right_pins -edge 2 -layer 3 -spreadType SIDE \
    -offsetEnd 2 -offsetStart 2 -spreadDirection clockwise \
    -pinWidth 0.06 -pinDepth 0.335 -fixOverlap 1

editPin -pin $bottom_pins -edge 3 -layer 4 -spreadType SIDE \
    -offsetEnd 2 -offsetStart 2 -spreadDirection counterclockwise \
    -pinWidth 0.06 -pinDepth 0.335 -fixOverlap 1

setPinAssignMode -pinEditInBatch false