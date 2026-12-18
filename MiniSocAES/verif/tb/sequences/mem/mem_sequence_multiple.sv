`ifndef MEM_SEQUENCE_MULTIPLE_SV
`define MEM_SEQUENCE_MULTIPLE_SV

class mem_sequence_multiple extends uvm_sequence #(mem_seq_item);

    `uvm_object_utils(mem_sequence_multiple)

    // Configuration
    bit        do_write  = 1;
    bit        do_read   = 1;
    bit [9:0]  base_addr = 10;
    int unsigned num_words = 4;

    bit [31:0] test_data [1024];

    function new(string name = "mem_sequence_multiple");
        super.new(name);
    endfunction

    task body();

        mem_seq_item req;

        if (num_words < 1 || num_words > 1024)
            `uvm_fatal("MEM_SEQUENCE",
                $sformatf("Invalid number of words: %0d", num_words))

        if (int'(base_addr) + num_words > 1024)
            `uvm_fatal("MEM_SEQUENCE",
                "Memory address out of range")

        // WRITE
        if (do_write) begin

            for (int i = 0; i < num_words; i++) begin

                req = mem_seq_item::type_id::create(
                    $sformatf("write_req_%0d", i)
                );

                start_item(req);

                req.op    = mem_seq_item::MEM_WRITE;
                req.addr  = base_addr + i;
                req.wdata = test_data[i];

                req.mem_clk_period = 10ns;

                finish_item(req);

            end
        end

        // READ
        if (do_read) begin

            for (int i = 0; i < num_words; i++) begin

                req = mem_seq_item::type_id::create(
                    $sformatf("read_req_%0d", i)
                );

                start_item(req);

                req.op   = mem_seq_item::MEM_READ;
                req.addr = base_addr + i;

                req.mem_clk_period = 10ns;

                finish_item(req);

            end
        end

    endtask

endclass

`endif
