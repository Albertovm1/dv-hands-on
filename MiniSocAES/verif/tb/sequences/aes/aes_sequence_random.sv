
`ifndef AES_SEQUENCE_RANDOM_SV
`define AES_SEQUENCE_RANDOM_SV

class aes_sequence_random extends uvm_sequence;

    `uvm_object_utils(aes_sequence_random)
    `uvm_declare_p_sequencer(minisoc_virtual_sequencer)

    // ---------------------------------------------------------
    // Sequences
    // ---------------------------------------------------------

    mem_sequence_random mem_seq;
    spi_sequence_random spi_seq;

    // ---------------------------------------------------------
    // Random configuration
    // ---------------------------------------------------------

    int unsigned num_blocks;

    bit [31:0] spi_read_data;

    int unsigned max_status_polls = 1000;

    function new(string name = "aes_sequence_random");
        super.new(name);
    endfunction

    // ---------------------------------------------------------
    // SPI WRITE using spi_sequence_random
    // ---------------------------------------------------------

    task spi_write(
        input bit [5:0] addr,
        input bit [31:0] data,
        input bit randomize_data = 0
    );

        spi_seq.num_transactions = 1;

        spi_seq.do_write = 1;
        spi_seq.do_read  = 0;

        spi_seq.random_addr = 0;
        spi_seq.fixed_addr  = addr;

        spi_seq.random_data = randomize_data;
        spi_seq.fixed_data  = data;

        spi_seq.start(p_sequencer.m_spi_sqr);

    endtask

    // ---------------------------------------------------------
    // SPI READ using spi_sequence_random
    // ---------------------------------------------------------

    task spi_read(
        input bit [5:0] addr,
        output bit [31:0] data
    );

        spi_seq.num_transactions = 1;

        spi_seq.do_write = 0;
        spi_seq.do_read  = 1;

        spi_seq.random_addr = 0;
        spi_seq.fixed_addr  = addr;

        spi_seq.start(p_sequencer.m_spi_sqr);

        data = spi_seq.last_read_data;

    endtask

    // ---------------------------------------------------------
    // Body
    // ---------------------------------------------------------

    task body();

        bit [31:0] status;
        bit pll_ready;
        bit aes_done;
        bit aes_error;

        // -----------------------------------------------------
        // Create sequences
        // -----------------------------------------------------

        mem_seq = mem_sequence_random::type_id::create("mem_seq");
        spi_seq = spi_sequence_random::type_id::create("spi_seq");

        // -----------------------------------------------------
        // Randomize number of AES blocks
        // -----------------------------------------------------

        num_blocks = $urandom_range(1, 8);

        `uvm_info("AES_RANDOM",
            $sformatf("Starting AES random test with %0d blocks",
                      num_blocks),
            UVM_LOW)

        // -----------------------------------------------------
        // 1. Prepare random input memory
        // -----------------------------------------------------

        mem_seq.do_write = 1;
        mem_seq.do_read  = 0;

        mem_seq.base_addr  = 0;
        mem_seq.num_blocks = num_blocks;

        mem_seq.start(p_sequencer.m_mem_sqr);

        // -----------------------------------------------------
        // 2. Configure random AES key (KEY0 - KEY3)
        // -----------------------------------------------------

        for (int i = 0; i < 4; i++) begin

            spi_write(
                6'h00 + i,
                '0,
                1
            );

        end

        // -----------------------------------------------------
        // 3. Configure random IV (IV0 - IV3)
        // -----------------------------------------------------

        for (int i = 0; i < 4; i++) begin

            spi_write(
                6'h04 + i,
                '0,
                1
            );

        end

        // -----------------------------------------------------
        // 4. Configure NUM_BLOCKS
        // -----------------------------------------------------

        spi_write(6'h0A, num_blocks);

        // -----------------------------------------------------
        // 5. Configure AES_CONTROL
        // ECB encryption, START = 0
        // -----------------------------------------------------

        spi_write(6'h0B, 32'h00000000);

        // -----------------------------------------------------
        // 6. Enable PLL, memory owned by USER
        // -----------------------------------------------------

        spi_write(6'h0E, 32'h00000002);

        // -----------------------------------------------------
        // 7. Wait for PLL ready
        // -----------------------------------------------------

        pll_ready = 0;

        for (int i = 0; i < max_status_polls; i++) begin

            spi_read(6'h0F, status);

            if (status[0]) begin
                pll_ready = 1;
                break;
            end

        end

        if (!pll_ready)
            `uvm_fatal("AES_RANDOM",
                "PLL did not become ready")

        // -----------------------------------------------------
        // 8. Give memory ownership to AES
        // -----------------------------------------------------

        spi_write(6'h0E, 32'h00000003);

        // -----------------------------------------------------
        // 9. Start AES ENCRYPTION
        // ECB, DECRYPT = 0, START = 1
        // -----------------------------------------------------

        spi_write(6'h0B, 32'h00000001);

        // -----------------------------------------------------
        // 10. Wait for encryption completion
        // -----------------------------------------------------

        aes_done  = 0;
        aes_error = 0;
        status    = '0;

        for (int i = 0; i < max_status_polls; i++) begin

            spi_read(6'h0C, status);

            if (status[2]) begin
                aes_error = 1;
                break;
            end

            if (status[1]) begin
                aes_done = 1;
                break;
            end

        end

        if (aes_error)
            `uvm_fatal("AES_RANDOM",
                "AES encryption reported an error")

        if (!aes_done)
            `uvm_fatal("AES_RANDOM",
                "AES encryption timed out")

        // -----------------------------------------------------
        // 11. Check encryption block count
        // -----------------------------------------------------

        if (status[11:3] != num_blocks)
            `uvm_error("AES_RANDOM",
                $sformatf(
                    "Encryption BLOCKS_DONE mismatch: expected=%0d observed=%0d",
                    num_blocks, status[11:3]
                ))

        `uvm_info("AES_RANDOM",
            $sformatf("Encryption completed: %0d blocks",
                      status[11:3]),
            UVM_LOW)

        // -----------------------------------------------------
        // 12. Configure AES DECRYPTION
        // ECB, DECRYPT = 1, START = 0
        // -----------------------------------------------------

        spi_write(6'h0B, 32'h00000002);

        // -----------------------------------------------------
        // 13. Start AES DECRYPTION
        // ECB, DECRYPT = 1, START = 1
        // -----------------------------------------------------

        spi_write(6'h0B, 32'h00000003);

        // -----------------------------------------------------
        // 14. Wait for decryption completion
        // -----------------------------------------------------

        aes_done  = 0;
        aes_error = 0;
        status    = '0;

        for (int i = 0; i < max_status_polls; i++) begin

            spi_read(6'h0C, status);

            if (status[2]) begin
                aes_error = 1;
                break;
            end

            if (status[1]) begin
                aes_done = 1;
                break;
            end

        end

        if (aes_error)
            `uvm_fatal("AES_RANDOM",
                "AES decryption reported an error")

        if (!aes_done)
            `uvm_fatal("AES_RANDOM",
                "AES decryption timed out")

        // -----------------------------------------------------
        // 15. Check decryption block count
        // -----------------------------------------------------

        if (status[11:3] != num_blocks)
            `uvm_error("AES_RANDOM",
                $sformatf(
                    "Decryption BLOCKS_DONE mismatch: expected=%0d observed=%0d",
                    num_blocks, status[11:3]
                ))

        `uvm_info("AES_RANDOM",
            $sformatf("Decryption completed: %0d blocks",
                      status[11:3]),
            UVM_LOW)

        // -----------------------------------------------------
        // 16. Return memory ownership to USER
        // -----------------------------------------------------

        spi_write(6'h0E, 32'h00000002);

        // -----------------------------------------------------
        // 17. Read memory after decryption
        // -----------------------------------------------------

        mem_seq.do_write = 0;
        mem_seq.do_read  = 1;

        mem_seq.base_addr  = 0;
        mem_seq.num_blocks = num_blocks;

        mem_seq.start(p_sequencer.m_mem_sqr);

        // -----------------------------------------------------
        // 18. Test completed
        // -----------------------------------------------------

        `uvm_info("AES_RANDOM",
            $sformatf(
                "AES random encryption/decryption test completed. Blocks processed: %0d",
                num_blocks
            ),
            UVM_LOW)

    endtask

endclass

`endif
