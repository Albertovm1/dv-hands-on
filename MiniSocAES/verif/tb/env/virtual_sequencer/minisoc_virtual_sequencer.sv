`ifndef MINISOC_VIRTUAL_SEQUENCER_SV
`define MINISOC_VIRTUAL_SEQUENCER_SV

class minisoc_virtual_sequencer #(
    parameter type CLK_ITEM = clk_seq_item,
    parameter type RST_ITEM = rst_seq_item,
    parameter type MEM_ITEM = mem_seq_item,
    parameter type SPI_ITEM = spi_seq_item
) extends uvm_sequencer;

    `uvm_component_param_utils(minisoc_virtual_sequencer #(
        CLK_ITEM,
        RST_ITEM,
        MEM_ITEM,
        SPI_ITEM
    ))

    typedef clk_sequencer #(
        CLK_ITEM
    ) clk_sequencer_t;

    typedef rst_sequencer #(
        RST_ITEM
    ) rst_sequencer_t;

    typedef mem_sequencer #(
        MEM_ITEM
    ) mem_sequencer_t;

    typedef spi_sequencer #(
        SPI_ITEM
    ) spi_sequencer_t;

    clk_sequencer_t m_clk_sqr;
    rst_sequencer_t m_rst_sqr;
    mem_sequencer_t m_mem_sqr;
    spi_sequencer_t m_spi_sqr;

    function new(
        string name = "minisoc_virtual_sequencer",
        uvm_component parent = null
    );
        super.new(name, parent);

        `uvm_info("VIRTUAL_SQR",
              "Virtual Sequencer created!",
              UVM_LOW)
    endfunction

endclass

`endif