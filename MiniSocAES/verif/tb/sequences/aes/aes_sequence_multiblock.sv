
`ifndef AES_SEQUENCE_MULTIBLOCK_SV
`define AES_SEQUENCE_MULTIBLOCK_SV

class aes_sequence_multiblock extends uvm_sequence;

    `uvm_object_utils(aes_sequence_multiblock)
    `uvm_declare_p_sequencer(minisoc_virtual_sequencer)

    localparam int MAX_BLOCKS = 8;

    function new(string name = "aes_sequence_multiblock");
        super.new(name);
    endfunction

    task body();

        mem_sequence_multiple mem_seq;
        spi_sequence_basic    spi_seq;

        bit [31:0] status;
        bit [31:0] pll_status;

        int timeout;

        `uvm_info("AES_MULTIBLOCK",
                  "Starting AES multi-block encryption/decryption test",
                  UVM_MEDIUM)

        // -----------------------------------------------------
        // 1. CREATE MEMORY AND SPI SEQUENCES
        // -----------------------------------------------------

        mem_seq = mem_sequence_multiple::type_id::create("mem_seq");
        spi_seq = spi_sequence_basic::type_id::create("spi_seq");

        // -----------------------------------------------------
        // 2. CONFIGURE AES KEY
        // -----------------------------------------------------

        `uvm_info("AES_MULTIBLOCK", "Configuring AES key", UVM_MEDIUM)

        for (int i = 0; i < 4; i++) begin

            spi_seq.do_read   = 0;
            spi_seq.test_addr = i;
            spi_seq.test_data = 32'h00010203 +
                                (i * 32'h04040404);

            spi_seq.start(p_sequencer.m_spi_sqr);

        end

        // -----------------------------------------------------
        // 3. ENABLE PLL
        // -----------------------------------------------------

        spi_seq.do_read   = 0;
        spi_seq.test_addr = 6'h0E;
        spi_seq.test_data = 32'h00000002;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // -----------------------------------------------------
        // 4. WAIT FOR PLL LOCK
        // -----------------------------------------------------

        `uvm_info("AES_MULTIBLOCK", "Waiting for PLL lock", UVM_MEDIUM)

        timeout = 0;
        pll_status = 0;

        do begin

            spi_seq.do_read   = 1;
            spi_seq.test_addr = 6'h0F;

            spi_seq.start(p_sequencer.m_spi_sqr);

            pll_status = spi_seq.read_data;

            timeout++;

        end while ((pll_status[0] == 0) && (timeout < 1000));

        if (pll_status[0] == 0)
            `uvm_fatal("AES_MULTIBLOCK", "PLL lock timeout")

        // -----------------------------------------------------
        // 5. CONFIGURE ECB MODE
        // -----------------------------------------------------

        // AES_CONTROL:
        // START   = 0
        // DECRYPT = 0
        // MODE    = ECB (0)

        spi_seq.do_read   = 0;
        spi_seq.test_addr = 6'h0B;
        spi_seq.test_data = 32'h00000000;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // -----------------------------------------------------
        // 6. TEST FROM 1 TO MAX_BLOCKS
        // -----------------------------------------------------

        for (int n = 1; n <= MAX_BLOCKS; n++) begin

            `uvm_info("AES_MULTIBLOCK",
                      $sformatf("Testing %0d AES block(s)", n),
                      UVM_MEDIUM)

            // ---------------------------------------------
            // 6.1. PREPARE ORIGINAL INPUT MEMORY
            // ---------------------------------------------

            mem_seq.do_write  = 1;
            mem_seq.do_read   = 0;
            mem_seq.base_addr = 0;
            mem_seq.num_words = 4 * n;

            for (int w = 0; w < 4*n; w++) begin

                mem_seq.test_data[w] =
                    32'hA5A50000 ^ (n << 8) ^ w;

            end

            mem_seq.start(p_sequencer.m_mem_sqr);

            // ---------------------------------------------
            // 6.2. CONFIGURE NUMBER OF BLOCKS
            // ---------------------------------------------

            spi_seq.do_read   = 0;
            spi_seq.test_addr = 6'h0A;
            spi_seq.test_data = n;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.3. CONFIGURE ENCRYPTION
            // ---------------------------------------------

            // START   = 0
            // DECRYPT = 0
            // MODE    = ECB

            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = 32'h00000000;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.4. GIVE MEMORY OWNERSHIP TO AES
            // ---------------------------------------------

            spi_seq.test_addr = 6'h0E;
            spi_seq.test_data = 32'h00000003;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.5. START ENCRYPTION
            // ---------------------------------------------

            `uvm_info("AES_MULTIBLOCK",
                      $sformatf("Starting ENCRYPTION of %0d block(s)", n),
                      UVM_MEDIUM)

            // START   = 1
            // DECRYPT = 0
            // MODE    = ECB

            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = 32'h00000001;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.6. WAIT FOR ENCRYPTION COMPLETION
            // ---------------------------------------------

            timeout = 0;
            status = 0;

            do begin

                spi_seq.do_read   = 1;
                spi_seq.test_addr = 6'h0C;

                spi_seq.start(p_sequencer.m_spi_sqr);

                status = spi_seq.read_data;

                if (status[2])
                    `uvm_fatal("AES_MULTIBLOCK",
                               $sformatf("ENCRYPTION error for %0d blocks", n))

                timeout++;

            end while ((status[1] == 0) && (timeout < 1000));

            if (status[1] == 0)
                `uvm_fatal("AES_MULTIBLOCK",
                           $sformatf("ENCRYPTION timeout for %0d blocks", n))

            if (status[0])
                `uvm_fatal("AES_MULTIBLOCK",
                           "AES still BUSY after ENCRYPTION")

            if (status[11:3] != n)
                `uvm_fatal("AES_MULTIBLOCK",
                           $sformatf("ENCRYPTION: expected %0d blocks, got %0d",
                                     n, status[11:3]))

            `uvm_info("AES_MULTIBLOCK",
                      $sformatf("ENCRYPTION completed: %0d block(s)", n),
                      UVM_MEDIUM)

            // ---------------------------------------------
            // 6.7. CONFIGURE DECRYPTION
            // ---------------------------------------------

            // IMPORTANTE:
            // A memoria continua sob controle do AES.
            // O ciphertext permanece na memoria.
            //
            // START   = 0
            // DECRYPT = 1
            // MODE    = ECB

            spi_seq.do_read   = 0;
            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = 32'h00000002;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.8. START DECRYPTION
            // ---------------------------------------------

            `uvm_info("AES_MULTIBLOCK",
                      $sformatf("Starting DECRYPTION of %0d block(s)", n),
                      UVM_MEDIUM)

            // START   = 1
            // DECRYPT = 1
            // MODE    = ECB

            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = 32'h00000003;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.9. WAIT FOR DECRYPTION COMPLETION
            // ---------------------------------------------

            timeout = 0;
            status = 0;

            do begin

                spi_seq.do_read   = 1;
                spi_seq.test_addr = 6'h0C;

                spi_seq.start(p_sequencer.m_spi_sqr);

                status = spi_seq.read_data;

                if (status[2])
                    `uvm_fatal("AES_MULTIBLOCK",
                               $sformatf("DECRYPTION error for %0d blocks", n))

                timeout++;

            end while ((status[1] == 0) && (timeout < 1000));

            if (status[1] == 0)
                `uvm_fatal("AES_MULTIBLOCK",
                           $sformatf("DECRYPTION timeout for %0d blocks", n))

            if (status[0])
                `uvm_fatal("AES_MULTIBLOCK",
                           "AES still BUSY after DECRYPTION")

            if (status[11:3] != n)
                `uvm_fatal("AES_MULTIBLOCK",
                           $sformatf("DECRYPTION: expected %0d blocks, got %0d",
                                     n, status[11:3]))

            `uvm_info("AES_MULTIBLOCK",
                      $sformatf("DECRYPTION completed: %0d block(s)", n),
                      UVM_MEDIUM)

            // ---------------------------------------------
            // 6.10. RETURN MEMORY OWNERSHIP TO USER
            // ---------------------------------------------

            spi_seq.do_read   = 0;
            spi_seq.test_addr = 6'h0E;
            spi_seq.test_data = 32'h00000002;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.11. READ FINAL DECRYPTED DATA
            // ---------------------------------------------

            mem_seq.do_write = 0;
            mem_seq.do_read  = 1;

            mem_seq.start(p_sequencer.m_mem_sqr);

            `uvm_info("AES_MULTIBLOCK",
                      $sformatf("Encryption + Decryption completed for %0d block(s)",
                                n),
                      UVM_MEDIUM)

        end

        // -----------------------------------------------------
        // 7. TEST COMPLETED
        // -----------------------------------------------------

        `uvm_info("AES_MULTIBLOCK",
                  "AES multi-block encryption/decryption test completed",
                  UVM_LOW)

    endtask

endclass

`endif
