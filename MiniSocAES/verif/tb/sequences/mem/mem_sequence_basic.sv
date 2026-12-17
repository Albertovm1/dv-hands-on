`ifndef MEM_SEQUENCE_BASIC_SV
`define MEM_SEQUENCE_BASIC_SV

class mem_sequence_basic extends uvm_sequence #(mem_seq_item);

    `uvm_object_utils(mem_sequence_basic)

    // Configuration
    bit        do_write  = 1;
    bit [9:0]  base_addr = 0;

    function new(string name = "mem_sequence_basic");
        super.new(name);
    endfunction

    task body();

        mem_seq_item req;

        // -------------------------------------------------
        // WRITE
        // -------------------------------------------------

        if (do_write) begin

            for (int i = 0; i < 4; i++) begin

                req = mem_seq_item::type_id::create(
                    $sformatf("write_req_%0d", i)
                );

                start_item(req);

                req.op = mem_seq_item::MEM_WRITE;
                req.addr = base_addr + i;

                if (i == 0)
                    req.wdata = 32'h00000078;
                else
                    req.wdata = 32'h00000000;

                req.mem_clk_period = 10ns;

                finish_item(req);

            end

        end

        // -------------------------------------------------
        // READ
        // -------------------------------------------------

        for (int i = 0; i < 4; i++) begin

            req = mem_seq_item::type_id::create(
                $sformatf("read_req_%0d", i)
            );

            start_item(req);

            req.op = mem_seq_item::MEM_READ;
            req.addr = base_addr + i;
            req.mem_clk_period = 10ns;

            finish_item(req);

        end

    endtask

endclass

`endif