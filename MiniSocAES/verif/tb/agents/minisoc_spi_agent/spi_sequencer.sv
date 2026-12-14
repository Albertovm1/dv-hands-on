`ifndef SPI_SEQUENCER_SV
`define SPI_SEQUENCER_SV

class spi_sequencer #(
    parameter type REQ = spi_seq_item
) extends uvm_sequencer #(REQ);

    `uvm_component_param_utils(spi_sequencer #(REQ))

    function new(string name = "spi_sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass
`endif