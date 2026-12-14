
`ifndef SPI_SEQUENCE_RANDOM_SV
`define SPI_SEQUENCE_RANDOM_SV

class spi_sequence_random extends uvm_sequence #(spi_seq_item);

    `uvm_object_utils(spi_sequence_random)

    function new(string name = "spi_sequence_random");
        super.new(name);
    endfunction

    task body();

        spi_seq_item req;

        bit [5:0] random_addr;
        bit [31:0] random_data;

        repeat (20) begin

            // WRITE

            req = spi_seq_item::type_id::create("req_write");

            start_item(req);

            if (!req.randomize() with {
                op == spi_seq_item::SPI_WRITE;
                addr inside {[6'h00:6'h09]};
            })
                `uvm_fatal("SPI_RANDOM",
                    "Failed to randomize SPI WRITE")

            req.spi_clk_period = 40ns;

            random_addr = req.addr;
            random_data = $urandom();

            req.wdata = random_data;

            finish_item(req);


            // READ

            req = spi_seq_item::type_id::create("req_read");

            start_item(req);

            if (!req.randomize() with {
                op == spi_seq_item::SPI_READ;
                addr == random_addr;
            })
                `uvm_fatal("SPI_RANDOM",
                    "Failed to randomize SPI READ")

            req.spi_clk_period = 40ns;

            finish_item(req);

        end

    endtask

endclass

`endif
