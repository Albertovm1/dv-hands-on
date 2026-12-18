`ifndef MINISOC_TEST_PKG_SV
`define MINISOC_TEST_PKG_SV

package minisoc_test_pkg;

    import uvm_pkg::*;
    import clk_agent_pkg::*;
    import rst_agent_pkg::*;
    import mem_agent_pkg::*;
    import spi_agent_pkg::*;

    import minisoc_env_pkg::*;
    import minisoc_virtual_sequence_pkg::*;


    `include "uvm_macros.svh"

    `include "minisoc_smoke_test.sv"
    `include "minisoc_aes_basic_test.sv"
    `include "minisoc_aes_multiblock_test.sv"
    `include "minisoc_aes_modes_test.sv"
    `include "minisoc_refmod_test.sv"

endpackage

`endif
