`ifndef AES_REFMOD_SV
`define AES_REFMOD_SV

class aes_refmod extends uvm_component;

    `uvm_component_utils(aes_refmod)

    uvm_tlm_analysis_fifo #(spi_seq_item) spi_fifo;
    uvm_tlm_analysis_fifo #(mem_seq_item) mem_fifo;

    // AES configuration
    bit [127:0] key;
    bit [127:0] iv;
    bit [31:0]  aes_control;
    bit [63:0]  counter;
    int unsigned num_blocks;

    // Reference memory
    bit [31:0] mem_shadow [0:1023];
    bit        mem_valid  [0:1023];

    // AES processing
    bit [127:0] block_in;
    bit [127:0] block_out;
    bit [127:0] state_iv;

    int mode;
    int is_decrypt;

    // Expected AES outputs
    bit [127:0] expected_blocks [0:255];


    function new(string name = "aes_refmod",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction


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
            mem_valid[i]  = 0;
        end

        foreach (expected_blocks[i])
            expected_blocks[i] = '0;
    endfunction


    task run_phase(uvm_phase phase);
        fork
            receive_spi_transactions();
            receive_mem_transactions();
        join
    endtask


    // ---------------------------------------------------------
    // Receive SPI configuration transactions
    // ---------------------------------------------------------
    task receive_spi_transactions();

        spi_seq_item item;

        forever begin
            spi_fifo.get(item);

            if (item.op != spi_seq_item::SPI_WRITE)
                continue;

            case (item.addr)

                6'h00: key[127:96] = item.wdata;
                6'h01: key[95:64]  = item.wdata;
                6'h02: key[63:32]  = item.wdata;
                6'h03: key[31:0]   = item.wdata;

                6'h04: iv[127:96] = item.wdata;
                6'h05: iv[95:64]  = item.wdata;
                6'h06: iv[63:32]  = item.wdata;
                6'h07: iv[31:0]   = item.wdata;

                6'h08: counter[63:32] = item.wdata;
                6'h09: counter[31:0]  = item.wdata;

                6'h0A: num_blocks = item.wdata[8:0];

                6'h0B: begin
                    aes_control = item.wdata;

                    if (aes_control[0])
                        process_aes_operation();
                end

                default: ;
            endcase
        end
    endtask


    // ---------------------------------------------------------
    // Receive memory transactions
    // ---------------------------------------------------------
    task receive_mem_transactions();

        mem_seq_item item;

        forever begin
            mem_fifo.get(item);

            if (item.op == mem_seq_item::MEM_WRITE) begin
                mem_shadow[item.addr] = item.wdata;
                mem_valid[item.addr]  = 1'b1;
            end
        end
    endtask


    // ---------------------------------------------------------
    // AES reference processing
    // ---------------------------------------------------------
    task process_aes_operation();

        int i;
        int j;
        int base;

        // Read AES configuration
        mode       = aes_control[4:2];
        is_decrypt = aes_control[1];

        // Validate number of blocks
        if (num_blocks < 1 || num_blocks > 256)
            `uvm_fatal("AES_REFMOD",
                $sformatf("Invalid NUM_BLOCKS: %0d", num_blocks))

        // Initialize chaining state
        state_iv = iv;

        if (mode == 5)
            state_iv[63:0] = counter;

        // Process all requested blocks
        for (i = 0; i < num_blocks; i++) begin

            base = i * 4;

            // Check memory initialization
            for (j = 0; j < 4; j++) begin
                if (!mem_valid[base + j])
                    `uvm_fatal("AES_REFMOD",
                        $sformatf(
                            "Memory address %0d was not initialized",
                            base + j
                        ))
            end

            // Assemble 128-bit input block
            block_in = {
                mem_shadow[base],
                mem_shadow[base + 1],
                mem_shadow[base + 2],
                mem_shadow[base + 3]
            };

            // Call C++ AES reference model
            block_out = '0;

            c_aes_process(
                key,
                state_iv,
                block_in,
                block_out,
                mode,
                is_decrypt
            );

            // Store expected output
            expected_blocks[i] = block_out;

            // Update chaining state for next block
            case (mode)

                0: begin
                    // ECB: no chaining
                end

                1: begin
                    // CBC
                    state_iv = is_decrypt ? block_in : block_out;
                end

                2, 6: begin
                    // PCBC
                    state_iv = block_in ^ block_out;
                end

                3, 7: begin
                    // CFB
                    state_iv = is_decrypt ? block_in : block_out;
                end

                4: begin
                    // OFB
                    state_iv = block_in ^ block_out;
                end

                5: begin
                    // CTR
                    state_iv[63:0] = state_iv[63:0] + 64'd1;
                end

                default:
                    `uvm_fatal("AES_REFMOD",
                        $sformatf("Unsupported AES mode: %0d", mode))

            endcase

            `uvm_info("AES_REFMOD",
                $sformatf(
                    "BLOCK %0d | INPUT=%032h | EXPECTED=%032h",
                    i,
                    block_in,
                    expected_blocks[i]
                ),
                UVM_LOW)
        end

        `uvm_info("AES_REFMOD",
            $sformatf(
                "AES OPERATION COMPLETED | BLOCKS=%0d | MODE=%0d | DECRYPT=%0d",
                num_blocks,
                mode,
                is_decrypt
            ),
            UVM_LOW)

    endtask

endclass

`endif