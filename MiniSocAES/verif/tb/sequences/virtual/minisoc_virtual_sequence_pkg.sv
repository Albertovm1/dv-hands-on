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

    `include "minisoc_virtual_sequence_basic.sv"
    `include "../aes/aes_sequence_basic.sv"
    `include "minisoc_virtual_aes_sequence_basic.sv"
endpackage

`endif