`ifndef MINISOC_VIRTUAL_SEQUENCE_BASIC_SV
`define MINISOC_VIRTUAL_SEQUENCE_BASIC_SV

class minisoc_virtual_sequence_basic extends uvm_sequence #(uvm_sequence_item);

    `uvm_object_utils(minisoc_virtual_sequence_basic)

    `uvm_declare_p_sequencer(
        minisoc_virtual_sequencer #(
            clk_seq_item,
            rst_seq_item,
            mem_seq_item,
            spi_seq_item
        )
    )

    clk_sequence          clk_seq;
    rst_sequence_multiple rst_seq;
    mem_sequence_basic    mem_seq;
    spi_sequence_basic    spi_seq;

    function new(string name = "minisoc_virtual_sequence_basic");
        super.new(name);
    endfunction

    task body();

        `uvm_info("VIRTUAL_SEQ",
              "Virtual Sequence started!",
              UVM_LOW)

        clk_seq = clk_sequence::type_id::create("clk_seq");
        rst_seq = rst_sequence_multiple::type_id::create("rst_seq");
        mem_seq = mem_sequence_basic::type_id::create("mem_seq");
        spi_seq = spi_sequence_basic::type_id::create("spi_seq");

        clk_seq.start(p_sequencer.m_clk_sqr);
        rst_seq.start(p_sequencer.m_rst_sqr);
        mem_seq.start(p_sequencer.m_mem_sqr);
        spi_seq.start(p_sequencer.m_spi_sqr);

    endtask

endclass

`endif