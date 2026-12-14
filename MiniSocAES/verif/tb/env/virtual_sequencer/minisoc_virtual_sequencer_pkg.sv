`ifndef MINISOC_VIRTUAL_SEQUENCER_PKG_SV
`define MINISOC_VIRTUAL_SEQUENCER_PKG_SV

package minisoc_virtual_sequencer_pkg;

    timeunit 1ps;
    timeprecision 1ps;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    import clk_agent_pkg::*;
    import rst_agent_pkg::*;
    import mem_agent_pkg::*;
    import spi_agent_pkg::*;

    `include "minisoc_virtual_sequencer.sv"

endpackage
`endif