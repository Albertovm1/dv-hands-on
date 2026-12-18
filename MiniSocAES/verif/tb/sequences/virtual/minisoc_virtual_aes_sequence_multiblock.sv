
`ifndef MINISOC_VIRTUAL_AES_SEQUENCE_MULTIBLOCK_SV
`define MINISOC_VIRTUAL_AES_SEQUENCE_MULTIBLOCK_SV

class minisoc_virtual_aes_sequence_multiblock extends uvm_sequence;

    `uvm_object_utils(minisoc_virtual_aes_sequence_multiblock)
    `uvm_declare_p_sequencer(minisoc_virtual_sequencer)

    function new(string name = "minisoc_virtual_aes_sequence_multiblock");
        super.new(name);
    endfunction

    task body();

        clk_sequence          clk_seq;
        rst_sequence_multiple rst_seq;
        aes_sequence_multiblock aes_seq;

        `uvm_info("MINISOC_VIRTUAL_AES",
                  "Starting MiniSoC AES multiblock test",
                  UVM_LOW)

        // -----------------------------------------------------
        // 1. Start clock
        // -----------------------------------------------------

        clk_seq = clk_sequence::type_id::create("clk_seq");

        fork
            clk_seq.start(p_sequencer.m_clk_sqr);
        join_none

        // -----------------------------------------------------
        // 2. Apply reset
        // -----------------------------------------------------

        rst_seq = rst_sequence_multiple::type_id::create("rst_seq");

        rst_seq.start(p_sequencer.m_rst_sqr);

        // -----------------------------------------------------
        // 3. Execute AES multiblock scenario
        // -----------------------------------------------------

        `uvm_info("MINISOC_VIRTUAL_AES",
                  "Starting AES multiblock sequence",
                  UVM_LOW)

        aes_seq = aes_sequence_multiblock::type_id::create("aes_seq");

        aes_seq.start(p_sequencer);

        // -----------------------------------------------------
        // 4. Finish
        // -----------------------------------------------------

        `uvm_info("MINISOC_VIRTUAL_AES",
                  "MiniSoC AES multiblock test completed",
                  UVM_LOW)

    endtask

endclass

`endif
