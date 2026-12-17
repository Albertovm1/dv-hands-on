`ifndef SPI_SEQUENCE_BASIC_SV
`define SPI_SEQUENCE_BASIC_SV

class spi_sequence_basic extends uvm_sequence #(spi_seq_item);

    `uvm_object_utils(spi_sequence_basic)

    // Parameters
    bit        do_read   = 0;
    bit [5:0]  test_addr = 6'h05;
    bit [31:0] test_data = 32'h12345678;

    // Read result
    bit [31:0] read_data;

    function new(string name = "spi_sequence_basic");
        super.new(name);
    endfunction

    task body();

        spi_seq_item req;

        req = spi_seq_item::type_id::create("req");

        start_item(req);

        if (!req.randomize() with {
            addr == local::test_addr;
            wdata == local::test_data;

            if (local::do_read)
                op == spi_seq_item::SPI_READ;
            else
                op == spi_seq_item::SPI_WRITE;
        })
            `uvm_fatal("SPI_SEQUENCE", "Failed to randomize SPI transaction")

        req.spi_clk_period = 40ns;

        finish_item(req);

        if (do_read)
            read_data = req.rdata;

    endtask

endclass

`endif