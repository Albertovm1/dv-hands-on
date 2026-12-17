
`ifndef MINISOC_REFMOD_TEST_SV
`define MINISOC_REFMOD_TEST_SV

class minisoc_refmod_test extends uvm_test;

    `uvm_component_utils(minisoc_refmod_test)

    bit [127:0] key;
    bit [127:0] iv;
    bit [127:0] block_in;
    bit [127:0] block_out;
    bit [127:0] encrypted_block;
    bit [127:0] expected;

    int pass_count;
    int fail_count;

    function new(string name = "minisoc_refmod_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);

        phase.raise_objection(this);

        // -----------------------------------------------------
        // Initial values
        // -----------------------------------------------------
        key = 128'h000102030405060708090A0B0C0D0E0F;

        iv = 128'h00000000000000000000000000000000;

        block_in = 128'h00112233445566778899AABBCCDDEEFF;

        expected = block_in;

        pass_count = 0;
        fail_count = 0;

        `uvm_info("REFMOD_TEST",
            "Starting AES REFMOD tests: modes 0 to 7",
            UVM_LOW)

        // -----------------------------------------------------
        // TEST ALL MODES: ENCRYPTION + DECRYPTION
        // -----------------------------------------------------
        for (int mode = 0; mode < 8; mode++) begin

            `uvm_info("REFMOD_TEST",
                $sformatf("Starting MODE %0d ENCRYPTION", mode),
                UVM_LOW)

            // Preserve original plaintext
            block_in = expected;

            block_out = '0;

            // -------------------------------------------------
            // Encryption
            // -------------------------------------------------
            c_aes_process(
                key,
                iv,
                block_in,
                block_out,
                mode,
                0
            );

            encrypted_block = block_out;

            `uvm_info("REFMOD_TEST",
                $sformatf("MODE %0d ENCRYPT OUTPUT = %032h",
                          mode, encrypted_block),
                UVM_LOW)

            // -------------------------------------------------
            // Decryption
            // -------------------------------------------------
            `uvm_info("REFMOD_TEST",
                $sformatf("Starting MODE %0d DECRYPTION", mode),
                UVM_LOW)

            block_in = encrypted_block;
            block_out = '0;

            c_aes_process(
                key,
                iv,
                block_in,
                block_out,
                mode,
                1
            );

            `uvm_info("REFMOD_TEST",
                $sformatf("MODE %0d DECRYPT OUTPUT = %032h",
                          mode, block_out),
                UVM_LOW)

            `uvm_info("REFMOD_TEST",
                $sformatf("MODE %0d EXPECTED = %032h",
                          mode, expected),
                UVM_LOW)

            // -------------------------------------------------
            // Comparison
            // -------------------------------------------------
            if (block_out !== expected) begin

                fail_count++;

                `uvm_error("REFMOD_TEST",
                    $sformatf(
                        "MODE %0d FAIL: Expected %032h, received %032h",
                        mode, expected, block_out
                    ))

            end
            else begin

                pass_count++;

                `uvm_info("REFMOD_TEST",
                    $sformatf(
                        "PASS: MODE %0d ENCRYPTION + DECRYPTION",
                        mode
                    ),
                    UVM_LOW)

            end

        end

        // -----------------------------------------------------
        // Summary
        // -----------------------------------------------------
        `uvm_info("REFMOD_TEST",
            "========================================",
            UVM_LOW)

        `uvm_info("REFMOD_TEST",
            $sformatf("TOTAL PASSED: %0d", pass_count),
            UVM_LOW)

        `uvm_info("REFMOD_TEST",
            $sformatf("TOTAL FAILED: %0d", fail_count),
            UVM_LOW)

        `uvm_info("REFMOD_TEST",
            "========================================",
            UVM_LOW)

        if (fail_count == 0) begin
            `uvm_info("REFMOD_TEST",
                "ALL REFMOD ROUND-TRIP TESTS PASSED",
                UVM_LOW)
        end
        else begin
            `uvm_error("REFMOD_TEST",
                "SOME REFMOD ROUND-TRIP TESTS FAILED")
        end

        phase.drop_objection(this);

    endtask

endclass

`endif
