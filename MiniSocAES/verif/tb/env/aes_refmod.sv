
`ifndef AES_REFMOD_SV
`define AES_REFMOD_SV

class aes_refmod extends uvm_component;

    `uvm_component_utils(aes_refmod)

    uvm_tlm_analysis_fifo #(spi_seq_item) spi_fifo;
    uvm_tlm_analysis_fifo #(mem_seq_item) mem_fifo;

    // ---------------------------------------------------------
    // AES configuration
    // ---------------------------------------------------------
    bit [127:0] key;
    bit [127:0] iv;
    bit [31:0]  aes_control;
    bit [63:0]  counter;

    int unsigned num_blocks;

    // ---------------------------------------------------------
    // Reference memory
    // ---------------------------------------------------------
    bit [31:0] mem_shadow [0:1023];
    bit        mem_valid  [0:1023];

    // ---------------------------------------------------------
    // AES processing
    // ---------------------------------------------------------
    bit [127:0] block_in;
    bit [127:0] block_out;
    bit [127:0] state_iv;

    int mode;
    int is_decrypt;

    // ---------------------------------------------------------
    // Reference results
    // ---------------------------------------------------------

    // Result of the current operation
    bit [127:0] expected_blocks [0:255];

    // Ciphertext independently calculated during encryption.
    // It will be used as input for reference decryption.
    bit [127:0] encrypted_blocks [0:255];

    bit encrypted_valid [0:255];


    // ---------------------------------------------------------
    // Constructor
    // ---------------------------------------------------------
    function new(string name = "aes_refmod",
                 uvm_component parent = null);

        super.new(name, parent);

    endfunction


    // ---------------------------------------------------------
    // BUILD PHASE
    // ---------------------------------------------------------
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        spi_fifo = new("spi_fifo", this);
        mem_fifo = new("mem_fifo", this);

        key         = '0;
        iv          = '0;
        aes_control = '0;
        counter     = '0;
        num_blocks  = 0;

        block_in  = '0;
        block_out = '0;
        state_iv  = '0;

        mode       = 0;
        is_decrypt = 0;

        foreach (mem_shadow[i]) begin
            mem_shadow[i] = '0;
            mem_valid[i]  = 1'b0;
        end

        foreach (expected_blocks[i])
            expected_blocks[i] = '0;

        foreach (encrypted_blocks[i]) begin
            encrypted_blocks[i] = '0;
            encrypted_valid[i]  = 1'b0;
        end

    endfunction


    // ---------------------------------------------------------
    // RUN PHASE
    // ---------------------------------------------------------
    task run_phase(uvm_phase phase);

        fork
            receive_spi_transactions();
            receive_mem_transactions();
        join

    endtask


    // ---------------------------------------------------------
    // RECEIVE MEMORY TRANSACTIONS
    // ---------------------------------------------------------
    task receive_mem_transactions();

        mem_seq_item item;

        forever begin

            mem_fifo.get(item);

            if (item.op == mem_seq_item::MEM_WRITE) begin

                if (item.addr < 1024) begin

                    mem_shadow[item.addr] = item.wdata;
                    mem_valid[item.addr]  = 1'b1;

                    `uvm_info("AES_REFMOD",
                        $sformatf(
                            "MEM UPDATE | ADDR=%03d | DATA=%08h",
                            item.addr,
                            item.wdata
                        ),
                        UVM_HIGH)

                end
                else begin

                    `uvm_error("AES_REFMOD",
                        $sformatf(
                            "Invalid memory address: %0d",
                            item.addr
                        ))

                end

            end

        end

    endtask


    // ---------------------------------------------------------
    // RECEIVE SPI TRANSACTIONS
    // ---------------------------------------------------------
    task receive_spi_transactions();

        spi_seq_item item;

        forever begin

            spi_fifo.get(item);

            if (item.op != spi_seq_item::SPI_WRITE)
                continue;

            case (item.addr)

                // KEY
                6'h00: key[127:96] = item.wdata;
                6'h01: key[95:64]  = item.wdata;
                6'h02: key[63:32]  = item.wdata;
                6'h03: key[31:0]   = item.wdata;

                // IV
                6'h04: iv[127:96] = item.wdata;
                6'h05: iv[95:64]  = item.wdata;
                6'h06: iv[63:32]  = item.wdata;
                6'h07: iv[31:0]   = item.wdata;

                // COUNTER
                6'h08: counter[63:32] = item.wdata;
                6'h09: counter[31:0]  = item.wdata;

                // NUMBER OF BLOCKS
                6'h0A: num_blocks = item.wdata[8:0];

                // AES CONTROL
                6'h0B: begin

                    aes_control = item.wdata;

                    if (item.wdata[0]) begin

                        process_aes_operation();

                    end

                end

                default: ;

            endcase

        end

    endtask


    // ---------------------------------------------------------
    // AES REFERENCE MODEL
    // ---------------------------------------------------------
    task process_aes_operation();

        int i;
        int j;
        int base;

        // Read configuration
        mode       = aes_control[4:2];
        is_decrypt = aes_control[1];

        // -----------------------------------------------------
        // Validate mode
        // -----------------------------------------------------
        if (mode > 5) begin

            `uvm_fatal("AES_REFMOD",
                $sformatf(
                    "Unsupported AES mode: %0d",
                    mode
                ))

        end

        // -----------------------------------------------------
        // Validate number of blocks
        // -----------------------------------------------------
        if (num_blocks < 1 || num_blocks > 256) begin

            `uvm_fatal("AES_REFMOD",
                $sformatf(
                    "Invalid NUM_BLOCKS: %0d",
                    num_blocks
                ))

        end

        // -----------------------------------------------------
        // Clear current expected outputs
        // -----------------------------------------------------
        foreach (expected_blocks[i])
            expected_blocks[i] = '0;


        // -----------------------------------------------------
        // Encryption: start a new reference transaction
        // -----------------------------------------------------
        if (!is_decrypt) begin

            foreach (encrypted_blocks[i]) begin
                encrypted_blocks[i] = '0;
                encrypted_valid[i]  = 1'b0;
            end

        end


        // -----------------------------------------------------
        // Initialize chaining state
        // -----------------------------------------------------
        state_iv = iv;

        if (mode == 5)
            state_iv[63:0] = counter;


        // -----------------------------------------------------
        // Operation header
        // -----------------------------------------------------
        `uvm_info("AES_REFMOD",
            $sformatf(
                "========== AES %s | MODE=%0d | BLOCKS=%0d ==========",
                is_decrypt ? "DECRYPTION" : "ENCRYPTION",
                mode,
                num_blocks
            ),
            UVM_LOW)

        `uvm_info("AES_REFMOD",
            $sformatf(
                "KEY=%032h | IV=%032h | COUNTER=%016h",
                key,
                iv,
                counter
            ),
            UVM_LOW)


        // -----------------------------------------------------
        // Process blocks
        // -----------------------------------------------------
        for (i = 0; i < num_blocks; i++) begin

            base = i * 4;


            // -------------------------------------------------
            // ENCRYPTION INPUT
            // Read plaintext from reference memory.
            // -------------------------------------------------
            if (!is_decrypt) begin

                for (j = 0; j < 4; j++) begin

                    if (!mem_valid[base + j]) begin

                        `uvm_fatal("AES_REFMOD",
                            $sformatf(
                                "Plaintext memory address %0d was not initialized before AES START",
                                base + j
                            ))

                    end

                end

                block_in = {
                    mem_shadow[base],
                    mem_shadow[base + 1],
                    mem_shadow[base + 2],
                    mem_shadow[base + 3]
                };

            end


            // -------------------------------------------------
            // DECRYPTION INPUT
            // Use independently calculated ciphertext.
            // Do NOT use plaintext from mem_shadow.
            // -------------------------------------------------
            else begin

                if (!encrypted_valid[i]) begin

                    `uvm_fatal("AES_REFMOD",
                        $sformatf(
                            "No reference ciphertext available for block %0d. Encryption must run before decryption.",
                            i
                        ))

                end

                block_in = encrypted_blocks[i];

            end


            // -------------------------------------------------
            // Independent AES calculation
            // -------------------------------------------------
            block_out = '0;

            c_aes_process(
                key,
                state_iv,
                block_in,
                block_out,
                mode,
                is_decrypt
            );


            // -------------------------------------------------
            // Save expected result
            // -------------------------------------------------
            expected_blocks[i] = block_out;


            // -------------------------------------------------
            // Save ciphertext during encryption
            // -------------------------------------------------
            if (!is_decrypt) begin

                encrypted_blocks[i] = block_out;
                encrypted_valid[i]  = 1'b1;

            end


            // -------------------------------------------------
            // Print input
            // -------------------------------------------------
            `uvm_info("AES_REFMOD",
                $sformatf(
                    "REF INPUT  | DIR=%s | MODE=%0d | BLOCK=%0d | DATA=%032h",
                    is_decrypt ? "DEC" : "ENC",
                    mode,
                    i,
                    block_in
                ),
                UVM_LOW)


            // -------------------------------------------------
            // Print independently calculated output
            // -------------------------------------------------
            `uvm_info("AES_REFMOD",
                $sformatf(
                    "REF OUTPUT | DIR=%s | MODE=%0d | BLOCK=%0d | DATA=%032h",
                    is_decrypt ? "DEC" : "ENC",
                    mode,
                    i,
                    expected_blocks[i]
                ),
                UVM_LOW)


            // -------------------------------------------------
            // Update chaining state
            // Must match aux_aes.cpp implementation.
            // -------------------------------------------------
            case (mode)

                0: begin
                    // ECB: no chaining
                end

                1: begin
                    // CBC
                    state_iv = is_decrypt ? block_in : block_out;
                end

                2: begin
                    // PCBC
                    state_iv = block_in ^ block_out;
                end

                3: begin
                    // CFB
                    state_iv = is_decrypt ? block_in : block_out;
                end

                4: begin
                    // OFB
                    state_iv = block_in ^ block_out;
                end

                5: begin
                    // CTR
                    state_iv[63:0] =
                        state_iv[63:0] + 64'd1;
                end

                default: begin

                    `uvm_fatal("AES_REFMOD",
                        "Invalid AES mode")

                end

            endcase

        end


        // -----------------------------------------------------
        // Operation completed
        // -----------------------------------------------------
        `uvm_info("AES_REFMOD",
            $sformatf(
                "REFERENCE COMPLETED | DIR=%s | MODE=%0d | BLOCKS=%0d",
                is_decrypt ? "DEC" : "ENC",
                mode,
                num_blocks
            ),
            UVM_LOW)

    endtask

endclass

`endif
