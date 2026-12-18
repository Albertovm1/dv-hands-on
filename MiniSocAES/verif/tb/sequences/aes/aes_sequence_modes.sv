
`ifndef AES_SEQUENCE_MODES_SV
`define AES_SEQUENCE_MODES_SV

class aes_sequence_modes extends uvm_sequence;

    `uvm_object_utils(aes_sequence_modes)
    `uvm_declare_p_sequencer(minisoc_virtual_sequencer)

    localparam int NUM_AES_MODES = 6;

    function new(string name = "aes_sequence_modes");
        super.new(name);
    endfunction

    task body();

        mem_sequence_multiple mem_seq;
        spi_sequence_basic    spi_seq;

        bit [31:0] status;
        bit [31:0] pll_status;

        int timeout;

        `uvm_info("AES_MODES",
                  "Starting AES encryption/decryption modes test",
                  UVM_MEDIUM)

        mem_seq = mem_sequence_multiple::type_id::create("mem_seq");
        spi_seq = spi_sequence_basic::type_id::create("spi_seq");

        // -----------------------------------------------------
        // 1. ENABLE PLL
        // -----------------------------------------------------

        spi_seq.do_read   = 0;
        spi_seq.test_addr = 6'h0E;
        spi_seq.test_data = 32'h00000002;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // -----------------------------------------------------
        // 2. WAIT FOR PLL LOCK
        // -----------------------------------------------------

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
            `uvm_fatal("AES_MODES", "PLL lock timeout")

        // -----------------------------------------------------
        // 3. CONFIGURE AES KEY
        // -----------------------------------------------------

        for (int i = 0; i < 4; i++) begin

            spi_seq.do_read   = 0;
            spi_seq.test_addr = i;
            spi_seq.test_data = 32'h00010203 +
                                (i * 32'h04040404);

            spi_seq.start(p_sequencer.m_spi_sqr);

        end

        // -----------------------------------------------------
        // 4. TEST SIX SUPPORTED AES MODES
        // -----------------------------------------------------

        for (int mode = 0; mode < NUM_AES_MODES; mode++) begin

            `uvm_info("AES_MODES",
                      $sformatf("Testing AES mode %0d", mode),
                      UVM_MEDIUM)

            // ---------------------------------------------
            // 4.1. PREPARE ORIGINAL INPUT BLOCK
            // ---------------------------------------------

            mem_seq.do_write  = 1;
            mem_seq.do_read   = 0;
            mem_seq.base_addr = 0;
            mem_seq.num_words = 4;

            mem_seq.test_data[0] = 32'h00000078;
            mem_seq.test_data[1] = 32'h00000000;
            mem_seq.test_data[2] = 32'h00000000;
            mem_seq.test_data[3] = 32'h00000000;

            mem_seq.start(p_sequencer.m_mem_sqr);

            // ---------------------------------------------
            // 4.2. CONFIGURE NUMBER OF BLOCKS
            // ---------------------------------------------

            spi_seq.do_read   = 0;
            spi_seq.test_addr = 6'h0A;
            spi_seq.test_data = 32'd1;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 4.3. CONFIGURE ENCRYPTION MODE
            // ---------------------------------------------

            // START   = 0
            // DECRYPT = 0
            // MODE    = mode

            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = (mode << 2);

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 4.4. GIVE MEMORY OWNERSHIP TO AES
            // ---------------------------------------------

            spi_seq.test_addr = 6'h0E;
            spi_seq.test_data = 32'h00000003;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 4.5. START ENCRYPTION
            // ---------------------------------------------

            `uvm_info("AES_MODES",
                      $sformatf("Starting ENCRYPTION in mode %0d", mode),
                      UVM_MEDIUM)

            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = (mode << 2) | 32'h00000001;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 4.6. WAIT FOR ENCRYPTION COMPLETION
            // ---------------------------------------------

            timeout = 0;
            status = 0;

            do begin

                spi_seq.do_read   = 1;
                spi_seq.test_addr = 6'h0C;

                spi_seq.start(p_sequencer.m_spi_sqr);

                status = spi_seq.read_data;

                if (status[2])
                    `uvm_fatal("AES_MODES",
                               $sformatf("ENCRYPTION error in mode %0d",
                                         mode))

                timeout++;

            end while ((status[1] == 0) && (timeout < 1000));

            if (status[1] == 0)
                `uvm_fatal("AES_MODES",
                           $sformatf("ENCRYPTION timeout in mode %0d",
                                     mode))

            if (status[0])
                `uvm_fatal("AES_MODES",
                           $sformatf("AES still BUSY after ENCRYPTION mode %0d",
                                     mode))

            if (status[11:3] != 9'd1)
                `uvm_fatal("AES_MODES",
                           $sformatf("Incorrect ENCRYPTION block count in mode %0d",
                                     mode))

            `uvm_info("AES_MODES",
                      $sformatf("ENCRYPTION completed in mode %0d", mode),
                      UVM_MEDIUM)

            // ---------------------------------------------
            // 4.7. CONFIGURE DECRYPTION MODE
            // ---------------------------------------------

            spi_seq.do_read   = 0;
            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = (mode << 2) | 32'h00000002;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 4.8. START DECRYPTION
            // ---------------------------------------------

            `uvm_info("AES_MODES",
                      $sformatf("Starting DECRYPTION in mode %0d", mode),
                      UVM_MEDIUM)

            spi_seq.test_addr = 6'h0B;
            spi_seq.test_data = (mode << 2) | 32'h00000003;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 4.9. WAIT FOR DECRYPTION COMPLETION
            // ---------------------------------------------

            timeout = 0;
            status = 0;

            do begin

                spi_seq.do_read   = 1;
                spi_seq.test_addr = 6'h0C;

                spi_seq.start(p_sequencer.m_spi_sqr);

                status = spi_seq.read_data;

                if (status[2])
                    `uvm_fatal("AES_MODES",
                               $sformatf("DECRYPTION error in mode %0d",
                                         mode))

                timeout++;

            end while ((status[1] == 0) && (timeout < 1000));

            if (status[1] == 0)
                `uvm_fatal("AES_MODES",
                           $sformatf("DECRYPTION timeout in mode %0d",
                                     mode))

            if (status[0])
                `uvm_fatal("AES_MODES",
                           $sformatf("AES still BUSY after DECRYPTION mode %0d",
                                     mode))

            if (status[11:3] != 9'd1)
                `uvm_fatal("AES_MODES",
                           $sformatf("Incorrect DECRYPTION block count in mode %0d",
                                     mode))

            `uvm_info("AES_MODES",
                      $sformatf("DECRYPTION completed in mode %0d", mode),
                      UVM_MEDIUM)

            // ---------------------------------------------
            // 4.10. RETURN MEMORY OWNERSHIP TO USER
            // ---------------------------------------------

            spi_seq.do_read   = 0;
            spi_seq.test_addr = 6'h0E;
            spi_seq.test_data = 32'h00000002;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // ---------------------------------------------
            // 4.11. READ FINAL DECRYPTED BLOCK
            // ---------------------------------------------

            mem_seq.do_write = 0;
            mem_seq.do_read  = 1;

            mem_seq.start(p_sequencer.m_mem_sqr);

            `uvm_info("AES_MODES",
                      $sformatf("AES mode %0d encryption/decryption completed",
                                mode),
                      UVM_MEDIUM)

        end

        // -----------------------------------------------------
        // 5. TEST COMPLETED
        // -----------------------------------------------------

        `uvm_info("AES_MODES",
                  "AES encryption/decryption modes test completed",
                  UVM_LOW)

    endtask

endclass

`endif
