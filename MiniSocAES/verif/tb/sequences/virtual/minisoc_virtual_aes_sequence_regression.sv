
`ifndef MINISOC_VIRTUAL_AES_SEQUENCE_REGRESSION_SV
`define MINISOC_VIRTUAL_AES_SEQUENCE_REGRESSION_SV

class minisoc_virtual_aes_sequence_regression extends uvm_sequence;

    `uvm_object_utils(minisoc_virtual_aes_sequence_regression)
    `uvm_declare_p_sequencer(minisoc_virtual_sequencer)

    function new(string name = "minisoc_virtual_aes_sequence_regression");
        super.new(name);
    endfunction

    task body();

        minisoc_virtual_aes_sequence_basic          basic_seq;
        minisoc_virtual_aes_sequence_multiblock     multiblock_seq;
        minisoc_virtual_aes_sequence_modes          modes_seq;
        minisoc_virtual_aes_sequence_data_patterns  patterns_seq;
        minisoc_virtual_aes_sequence_random         random_seq;

        `uvm_info("AES_REGRESSION",
                  "Starting MiniSoC AES regression",
                  UVM_LOW)

        // -----------------------------------------------------
        // 1. Basic test
        // -----------------------------------------------------

        basic_seq = minisoc_virtual_aes_sequence_basic::type_id::create("basic_seq");

        basic_seq.start(p_sequencer);

        // -----------------------------------------------------
        // 2. Multiblock test
        // -----------------------------------------------------

        multiblock_seq = minisoc_virtual_aes_sequence_multiblock::type_id::create("multiblock_seq");

        multiblock_seq.start(p_sequencer);

        // -----------------------------------------------------
        // 3. AES modes test
        // -----------------------------------------------------

        modes_seq = minisoc_virtual_aes_sequence_modes::type_id::create("modes_seq");

        modes_seq.start(p_sequencer);

        // -----------------------------------------------------
        // 4. Data patterns test
        // -----------------------------------------------------

        patterns_seq = minisoc_virtual_aes_sequence_data_patterns::type_id::create("patterns_seq");

        patterns_seq.start(p_sequencer);

        // -----------------------------------------------------
        // 5. Random test
        // -----------------------------------------------------

        random_seq = minisoc_virtual_aes_sequence_random::type_id::create("random_seq");

        random_seq.start(p_sequencer);

        // -----------------------------------------------------
        // 6. Regression completed
        // -----------------------------------------------------

        `uvm_info("AES_REGRESSION",
                  "All MiniSoC AES regression tests completed",
                  UVM_LOW)

    endtask

endclass

`endif
