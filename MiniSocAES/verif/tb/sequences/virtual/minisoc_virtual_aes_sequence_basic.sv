`ifndef MINISOC_VIRTUAL_AES_SEQUENCE_BASIC_SV
`define MINISOC_VIRTUAL_AES_SEQUENCE_BASIC_SV

class minisoc_virtual_aes_sequence_basic extends uvm_sequence;

    `uvm_object_utils(minisoc_virtual_aes_sequence_basic)
    `uvm_declare_p_sequencer(minisoc_virtual_sequencer)

    function new(string name = "minisoc_virtual_aes_sequence_basic");
        super.new(name);
    endfunction

    task body();

        clk_sequence          clk_seq;
        rst_sequence_multiple rst_seq;
        aes_sequence_basic    aes_seq;

        `uvm_info("MINISOC_VIRTUAL_AES",
                  "Starting MiniSoC AES basic test",
                  UVM_LOW)

        clk_seq = clk_sequence::type_id::create("clk_seq");

        fork
            clk_seq.start(p_sequencer.m_clk_sqr);
        join_none

        rst_seq = rst_sequence_multiple::type_id::create("rst_seq");

        rst_seq.start(p_sequencer.m_rst_sqr);

        `uvm_info("MINISOC_VIRTUAL_AES",
                  "Starting AES basic sequence",
                  UVM_LOW)

        aes_seq = aes_sequence_basic::type_id::create("aes_seq");

        aes_seq.start(p_sequencer);

        `uvm_info("MINISOC_VIRTUAL_AES",
                  "MiniSoC AES basic test completed",
                  UVM_LOW)

    endtask

endclass

`endif
