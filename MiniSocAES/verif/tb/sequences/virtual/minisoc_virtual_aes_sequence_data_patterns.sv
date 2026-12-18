
`ifndef MINISOC_VIRTUAL_AES_SEQUENCE_DATA_PATTERNS_SV
`define MINISOC_VIRTUAL_AES_SEQUENCE_DATA_PATTERNS_SV

class minisoc_virtual_aes_sequence_data_patterns extends uvm_sequence;

    `uvm_object_utils(minisoc_virtual_aes_sequence_data_patterns)
    `uvm_declare_p_sequencer(minisoc_virtual_sequencer)

    function new(string name = "minisoc_virtual_aes_sequence_data_patterns");
        super.new(name);
    endfunction

    task body();

        clk_sequence              clk_seq;
        rst_sequence_multiple     rst_seq;
        aes_sequence_data_patterns aes_seq;

        `uvm_info("MINISOC_VIRTUAL_AES",
                  "Starting MiniSoC AES data patterns test",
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
        // 3. Execute AES data patterns scenario
        // -----------------------------------------------------

        `uvm_info("MINISOC_VIRTUAL_AES",
                  "Starting AES data patterns sequence",
                  UVM_LOW)

        aes_seq = aes_sequence_data_patterns::type_id::create("aes_seq");

        aes_seq.start(p_sequencer);

        // -----------------------------------------------------
        // 4. Finish
        // -----------------------------------------------------

        `uvm_info("MINISOC_VIRTUAL_AES",
                  "MiniSoC AES data patterns test completed",
                  UVM_LOW)

    endtask

endclass

`endif
