`ifndef MINISOC_AES_BASIC_TEST_SV
`define MINISOC_AES_BASIC_TEST_SV

class minisoc_aes_basic_test extends uvm_test;

    `uvm_component_utils(minisoc_aes_basic_test)

    minisoc_env env;
    minisoc_virtual_aes_sequence_basic virtual_aes_seq;

    function new(string name = "minisoc_aes_basic_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        env = minisoc_env::type_id::create("env", this);

    endfunction

    task run_phase(uvm_phase phase);

        super.run_phase(phase);

        phase.raise_objection(this);

        `uvm_info("MINISOC_AES_TEST",
                  "Starting MiniSoC AES basic test",
                  UVM_LOW)

        virtual_aes_seq =
            minisoc_virtual_aes_sequence_basic::type_id::create(
                "virtual_aes_seq");

        virtual_aes_seq.start(env.m_virtual_sequencer);

        `uvm_info("MINISOC_AES_TEST",
                  "MiniSoC AES basic test completed",
                  UVM_LOW)

        phase.drop_objection(this);

    endtask

endclass

`endif
