
`ifndef AES_SEQUENCE_DATA_PATTERNS_SV
`define AES_SEQUENCE_DATA_PATTERNS_SV

class aes_sequence_data_patterns extends uvm_sequence;

    `uvm_object_utils(aes_sequence_data_patterns)
    `uvm_declare_p_sequencer(minisoc_virtual_sequencer)

    function new(string name = "aes_sequence_data_patterns");
        super.new(name);
    endfunction

    task body();

        mem_sequence_data_patterns mem_seq;
        spi_sequence_basic         spi_seq;

        bit [31:0] patterns[4] = '{
            32'h00000000,
            32'hFFFFFFFF,
            32'hAAAAAAAA,
            32'h55555555
        };

        bit [31:0] status;
        bit [31:0] read_data;

        int unsigned timeout;

        // -----------------------------------------------------
        // 1. CREATE SEQUENCES
        // -----------------------------------------------------

        mem_seq = mem_sequence_data_patterns::type_id::create("mem_seq");
        spi_seq = spi_sequence_basic::type_id::create("spi_seq");

        // -----------------------------------------------------
        // 2. ENABLE PLL
        // -----------------------------------------------------

        spi_seq.test_addr = 6'h0E;
        spi_seq.test_data = 32'h00000002;
        spi_seq.do_read   = 0;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // -----------------------------------------------------
        // 3. WAIT FOR PLL LOCK
        // -----------------------------------------------------

        timeout = 0;
        read_data = 0;

        do begin

            spi_seq.test_addr = 6'h0F;
            spi_seq.do_read   = 1;

            spi_seq.start(p_sequencer.m_spi_sqr);

            read_data = spi_seq.read_data;

            timeout++;

            if (timeout >= 1000)
                `uvm_fatal("AES_PATTERN", "PLL lock timeout")

        end while (read_data[0] != 1'b1);

        // -----------------------------------------------------
        // 4. CONFIGURE AES KEY
        // -----------------------------------------------------

        spi_seq.do_read = 0;

        spi_seq.test_addr = 6'h00;
        spi_seq.test_data = 32'h00010203;
        spi_seq.start(p_sequencer.m_spi_sqr);

        spi_seq.test_addr = 6'h01;
        spi_seq.test_data = 32'h04050607;
        spi_seq.start(p_sequencer.m_spi_sqr);

        spi_seq.test_addr = 6'h02;
        spi_seq.test_data = 32'h08090A0B;
        spi_seq.start(p_sequencer.m_spi_sqr);

        spi_seq.test_addr = 6'h03;
        spi_seq.test_data = 32'h0C0D0E0F;
        spi_seq.start(p_sequencer.m_spi_sqr);

        // -----------------------------------------------------
        // 5. CONFIGURE ECB MODE AND ONE BLOCK
        // -----------------------------------------------------

        // NUM_BLOCKS = 1

        spi_seq.test_addr = 6'h0A;
        spi_seq.test_data = 32'h00000001;
        spi_seq.start(p_sequencer.m_spi_sqr);

        // START = 0
        // DECRYPT = 0
        // MODE = ECB

        spi_seq.test_addr = 6'h0B;
        spi_seq.test_data = 32'h00000000;
        spi_seq.start(p_sequencer.m_spi_sqr);

        // -----------------------------------------------------
        // 6. RUN THE FOUR DATA PATTERNS
        // -----------------------------------------------------

        foreach (patterns[i]) begin

            `uvm_info("AES_PATTERN",
                      $sformatf("Testing pattern %0d: %08h",
                                i, patterns[i]),
                      UVM_MEDIUM)

            // ---------------------------------------------
            // 6.1. WRITE ORIGINAL INPUT BLOCK
            // ---------------------------------------------

            mem_seq.base_addr = 0;
            mem_seq.do_write  = 1;
            mem_seq.do_read   = 0;

            foreach (mem_seq.test_patterns[j])
                mem_seq.test_patterns[j] = patterns[i];

            mem_seq.start(p_sequencer.m_mem_sqr);

            // ---------------------------------------------
            // 6.2. GIVE MEMORY OWNERSHIP TO AES
            // ---------------------------------------------

            spi_seq.do_read   = 0;
            spi_seq.test_addr = 6'h0E;
            spi_seq.test_data = 32'h00000003;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.3. START ENCRYPTION
            // ---------------------------------------------

            `uvm_info("AES_PATTERN",
                      $sformatf("Starting ENCRYPTION: %08h",
                                patterns[i]),
                      UVM_MEDIUM)

            // START = 1
            // DECRYPT = 0
            // MODE = ECB

            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = 32'h00000001;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.4. WAIT FOR ENCRYPTION DONE
            // ---------------------------------------------

            timeout = 0;
            status = 0;

            do begin

                spi_seq.test_addr = 6'h0C;
                spi_seq.do_read   = 1;

                spi_seq.start(p_sequencer.m_spi_sqr);

                status = spi_seq.read_data;

                if (status[2])
                    `uvm_fatal("AES_PATTERN",
                               $sformatf("ENCRYPTION error for pattern %08h",
                                         patterns[i]))

                timeout++;

            end while ((status[1] == 0) && (timeout < 1000));

            if (status[1] == 0)
                `uvm_fatal("AES_PATTERN",
                           "ENCRYPTION timeout")

            if (status[0])
                `uvm_fatal("AES_PATTERN",
                           "AES still BUSY after ENCRYPTION")

            if (status[11:3] != 9'd1)
                `uvm_fatal("AES_PATTERN",
                           "Incorrect ENCRYPTION BLOCKS_DONE")

            `uvm_info("AES_PATTERN",
                      "ENCRYPTION completed successfully",
                      UVM_MEDIUM)

            // ---------------------------------------------
            // 6.5. CONFIGURE DECRYPTION
            // ---------------------------------------------

            // START = 0
            // DECRYPT = 1
            // MODE = ECB

            spi_seq.do_read   = 0;
            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = 32'h00000002;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.6. START DECRYPTION
            // ---------------------------------------------

            `uvm_info("AES_PATTERN",
                      $sformatf("Starting DECRYPTION of pattern %08h",
                                patterns[i]),
                      UVM_MEDIUM)

            // START = 1
            // DECRYPT = 1
            // MODE = ECB

            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = 32'h00000003;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.7. WAIT FOR DECRYPTION DONE
            // ---------------------------------------------

            timeout = 0;
            status = 0;

            do begin

                spi_seq.test_addr = 6'h0C;
                spi_seq.do_read   = 1;

                spi_seq.start(p_sequencer.m_spi_sqr);

                status = spi_seq.read_data;

                if (status[2])
                    `uvm_fatal("AES_PATTERN",
                               $sformatf("DECRYPTION error for pattern %08h",
                                         patterns[i]))

                timeout++;

            end while ((status[1] == 0) && (timeout < 1000));

            if (status[1] == 0)
                `uvm_fatal("AES_PATTERN",
                           "DECRYPTION timeout")

            if (status[0])
                `uvm_fatal("AES_PATTERN",
                           "AES still BUSY after DECRYPTION")

            if (status[11:3] != 9'd1)
                `uvm_fatal("AES_PATTERN",
                           "Incorrect DECRYPTION BLOCKS_DONE")

            `uvm_info("AES_PATTERN",
                      "DECRYPTION completed successfully",
                      UVM_MEDIUM)

            // ---------------------------------------------
            // 6.8. RETURN MEMORY OWNERSHIP TO USER
            // ---------------------------------------------

            spi_seq.do_read   = 0;
            spi_seq.test_addr = 6'h0E;
            spi_seq.test_data = 32'h00000002;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 6.9. READ FINAL DECRYPTED BLOCK
            // ---------------------------------------------

            mem_seq.do_write = 0;
            mem_seq.do_read  = 1;

            mem_seq.start(p_sequencer.m_mem_sqr);

            `uvm_info("AES_PATTERN",
                      $sformatf("Pattern %08h encryption/decryption completed",
                                patterns[i]),
                      UVM_MEDIUM)

        end

        // -----------------------------------------------------
        // 7. TEST COMPLETED
        // -----------------------------------------------------

        `uvm_info("AES_PATTERN",
                  "All AES data patterns encryption/decryption tests completed",
                  UVM_LOW)

    endtask

endclass

`endif
