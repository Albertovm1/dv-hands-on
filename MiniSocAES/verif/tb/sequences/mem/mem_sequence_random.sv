
`ifndef MEM_SEQUENCE_RANDOM_SV
`define MEM_SEQUENCE_RANDOM_SV

class mem_sequence_random extends uvm_sequence #(mem_seq_item);

    `uvm_object_utils(mem_sequence_random)

    // Configuration
    bit do_write = 1;
    bit do_read  = 1;

    bit [9:0] base_addr = 0;

    int unsigned num_blocks = 1;

    function new(string name = "mem_sequence_random");
        super.new(name);
    endfunction

    task body();

        mem_seq_item req;

        // Validate configuration
        if (num_blocks < 1 || num_blocks > 256)
            `uvm_fatal("MEM_SEQUENCE_RANDOM",
                "num_blocks must be between 1 and 256")

        if ((base_addr + (num_blocks * 4)) > 1024)
            `uvm_fatal("MEM_SEQUENCE_RANDOM",
                "Memory address range exceeded")

        // -----------------------------------------------------
        // Write random data
        // -----------------------------------------------------

        if (do_write) begin

            for (int unsigned i = 0; i < (num_blocks * 4); i++) begin

                req = mem_seq_item::type_id::create(
                    $sformatf("write_req_%0d", i)
                );

                start_item(req);

                if (!req.randomize() with {
                    op == mem_seq_item::MEM_WRITE;
                    addr == (base_addr + i);
                }) begin
                    `uvm_fatal("MEM_SEQUENCE_RANDOM",
                        "Failed to randomize memory write")
                end

                req.mem_clk_period = 10ns;

                finish_item(req);

            end

        end

        // -----------------------------------------------------
        // Read memory data
        // -----------------------------------------------------

        if (do_read) begin

            for (int unsigned i = 0; i < (num_blocks * 4); i++) begin

                req = mem_seq_item::type_id::create(
                    $sformatf("read_req_%0d", i)
                );

                start_item(req);

                req.op             = mem_seq_item::MEM_READ;
                req.addr           = base_addr + i;
                req.mem_clk_period = 10ns;

                finish_item(req);

            end

        end

    endtask

endclass

`endif
