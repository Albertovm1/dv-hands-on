`ifndef SPI_SEQUENCE_REGISTERS_SV
`define SPI_SEQUENCE_REGISTERS_SV

class spi_sequence_registers extends uvm_sequence #(spi_seq_item);

    `uvm_object_utils(spi_sequence_registers)

    function new(string name = "spi_sequence_registers");
        super.new(name);
    endfunction

    task body();

        spi_seq_item req;

        bit [5:0]  addresses[] = {
            6'h00, 6'h01, 6'h02, 6'h03,
            6'h04, 6'h05, 6'h06, 6'h07,
            6'h08, 6'h09, 6'h0A
        };

        bit [31:0] test_data[] = {
            32'h12345678,
            32'hAAAAAAAA,
            32'h55555555,
            32'hFFFFFFFF,
            32'h11111111,
            32'h22222222,
            32'h33333333,
            32'h44444444,
            32'hABCDEF01,
            32'h98765432,
            32'h00000005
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
                `uvm_fatal("SPI_REG", "Failed to randomize SPI WRITE")

            req.spi_clk_period = 40ns;

            finish_item(req);

            // READ
            req = spi_seq_item::type_id::create("req_read");

            start_item(req);

            if (!req.randomize() with {
                op == spi_seq_item::SPI_READ;
                addr == addresses[i];
            })
                `uvm_fatal("SPI_REG", "Failed to randomize SPI READ")

            req.spi_clk_period = 40ns;

            finish_item(req);
        end

    endtask

endclass

`endif