`ifndef SPI_SEQUENCE_BOUNDARY_SV
`define SPI_SEQUENCE_BOUNDARY_SV

class spi_sequence_boundary extends uvm_sequence #(spi_seq_item);

    `uvm_object_utils(spi_sequence_boundary)

    function new(string name = "spi_sequence_boundary");
        super.new(name);
    endfunction

    task body();

        spi_seq_item req;

        bit [5:0] addresses[] = '{
            6'h00,
            6'h00,
            6'h0A,
            6'h0A
        };

        bit [31:0] test_data[] = '{
            32'h00000000,
            32'hFFFFFFFF,
            32'h00000001,
            32'h00000100
        };

        foreach (addresses[i]) begin

            // WRITE
            req = spi_seq_item::type_id::create("req_write");

            start_item(req);

            if (!req.randomize() with {
                op == spi_seq_item::SPI_WRITE;
                addr == addresses[i];
                wdata == test_data[i];
            })
                `uvm_fatal("SPI_BOUNDARY",
                    "Failed to randomize SPI WRITE")

            req.spi_clk_period = 40ns;

            finish_item(req);


            // READ
            req = spi_seq_item::type_id::create("req_read");

            start_item(req);

            if (!req.randomize() with {
                op == spi_seq_item::SPI_READ;
                addr == addresses[i];
            })
                `uvm_fatal("SPI_BOUNDARY",
                    "Failed to randomize SPI READ")

            req.spi_clk_period = 40ns;

            finish_item(req);

        end

    endtask

endclass

`endif
