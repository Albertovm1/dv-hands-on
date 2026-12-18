`ifndef SPI_AGENT_PKG_SV
`define SPI_AGENT_PKG_SV

package spi_agent_pkg;
    import uvm_pkg::*;
    `include "uvm_macros.svh"

    `include "spi_seq_item.sv"
    `include "spi_sequencer.sv"
    `include "spi_driver.sv"
    `include "spi_monitor.sv"
    `include "spi_agent.sv"
    
    `include "spi_sequence_basic.sv"
    `include "spi_sequence_boundary.sv"
    `include "spi_sequence_random.sv"
    `include "spi_sequence_registers.sv"
endpackage
`endif