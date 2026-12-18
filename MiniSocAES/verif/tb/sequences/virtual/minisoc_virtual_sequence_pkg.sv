`ifndef MINISOC_VIRTUAL_SEQUENCE_PKG_SV
`define MINISOC_VIRTUAL_SEQUENCE_PKG_SV

package minisoc_virtual_sequence_pkg;

    timeunit 1ps;
    timeprecision 1ps;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    import clk_agent_pkg::*;
    import rst_agent_pkg::*;
    import mem_agent_pkg::*;
    import spi_agent_pkg::*;

    import minisoc_virtual_sequencer_pkg::*;

    // Sequências AES
    `include "aes_sequence_basic.sv"
    `include "aes_sequence_multiblock.sv"
    `include "aes_sequence_modes.sv"
    `include "aes_sequence_data_patterns.sv"
    `include "aes_sequence_random.sv"


    `include "minisoc_virtual_sequence_basic.sv"
    `include "minisoc_virtual_aes_sequence_basic.sv"
    `include "minisoc_virtual_aes_sequence_multiblock.sv"
    `include "minisoc_virtual_aes_sequence_modes.sv"
    `include "minisoc_virtual_aes_sequence_data_patterns.sv"
    `include "minisoc_virtual_aes_sequence_random.sv"
    `include "minisoc_virtual_aes_sequence_regression.sv"

endpackage

`endif