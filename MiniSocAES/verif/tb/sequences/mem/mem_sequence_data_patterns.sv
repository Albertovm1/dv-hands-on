
`ifndef MEM_SEQUENCE_DATA_PATTERNS_SV
`define MEM_SEQUENCE_DATA_PATTERNS_SV

// Memory sequence using four 128-bit data patterns.
// Each pattern consists of four 32-bit words.

class mem_sequence_data_patterns extends uvm_sequence #(mem_seq_item);

    `uvm_object_utils(mem_sequence_data_patterns)

    // Configuration
    bit       do_write  = 1;
    bit       do_read   = 1;
    bit [9:0] base_addr = 15;

    // Four 32-bit words forming one 128-bit block
    bit [31:0] test_patterns [4] = '{
        32'h00000000,
        32'hFFFFFFFF,
        32'hAAAAAAAA,
        32'h55555555
    };

    function new(string name = "mem_sequence_data_patterns");
        super.new(name);
    endfunction

    task body();

        mem_seq_item req;

        // -----------------------------------------------------
        // 1. Write four words
        // -----------------------------------------------------

        if (do_write) begin

            for (int i = 0; i < 4; i++) begin

                req = mem_seq_item::type_id::create(
                    $sformatf("write_req_%0d", i)
                );

                start_item(req);

                req.op             = mem_seq_item::MEM_WRITE;
                req.addr           = base_addr + i;
                req.wdata          = test_patterns[i];
                req.mem_clk_period = 10ns;

                finish_item(req);

            end

        end

        // -----------------------------------------------------
        // 2. Read four words
        // -----------------------------------------------------

        if (do_read) begin

            for (int i = 0; i < 4; i++) begin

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
