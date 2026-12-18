
`ifndef SPI_SEQUENCE_RANDOM_SV
`define SPI_SEQUENCE_RANDOM_SV

class spi_sequence_random extends uvm_sequence #(spi_seq_item);

    `uvm_object_utils(spi_sequence_random)

    // ---------------------------------------------------------
    // Configuration
    // ---------------------------------------------------------

    int unsigned num_transactions = 20;

    bit do_write = 1;
    bit do_read  = 1;

    bit random_addr = 1;
    bit random_data = 1;

    bit [5:0] min_addr = 6'h00;
    bit [5:0] max_addr = 6'h09;

    bit [5:0] fixed_addr = 6'h00;
    bit [31:0] fixed_data = '0;

    bit [31:0] min_data = '0;
    bit [31:0] max_data = '1;

    bit read_after_write = 1;

    // ---------------------------------------------------------
    // Read result
    // ---------------------------------------------------------

    bit [31:0] last_read_data = '0;

    // ---------------------------------------------------------
    // Constructor
    // ---------------------------------------------------------

    function new(string name = "spi_sequence_random");
        super.new(name);
    endfunction

    // ---------------------------------------------------------
    // Body
    // ---------------------------------------------------------

    task body();

        spi_seq_item req;

        bit [5:0]  selected_addr;
        bit [31:0] selected_data;

        bit [5:0]  addr_min;
        bit [5:0]  addr_max;

        bit [31:0] data_min;
        bit [31:0] data_max;

        if (!do_write && !do_read)
            `uvm_fatal("SPI_RANDOM",
                "At least one operation must be enabled")

        if (min_addr > max_addr)
            `uvm_fatal("SPI_RANDOM",
                "Invalid address range")

        if (min_data > max_data)
            `uvm_fatal("SPI_RANDOM",
                "Invalid data range")

        // -----------------------------------------------------
        // Copy configuration limits
        // -----------------------------------------------------

        addr_min = min_addr;
        addr_max = max_addr;

        data_min = min_data;
        data_max = max_data;

        // Reset read result
        last_read_data = '0;

        repeat (num_transactions) begin

            // -------------------------------------------------
            // Select address
            // -------------------------------------------------

            if (random_addr) begin

                if (!std::randomize(selected_addr) with {
                    selected_addr inside {[addr_min:addr_max]};
                })
                    `uvm_fatal("SPI_RANDOM",
                        "Failed to randomize address")

            end
            else begin
                selected_addr = fixed_addr;
            end

            // -------------------------------------------------
            // Select data
            // -------------------------------------------------

            if (random_data) begin

                if (!std::randomize(selected_data) with {
                    selected_data inside {[data_min:data_max]};
                })
                    `uvm_fatal("SPI_RANDOM",
                        "Failed to randomize data")

            end
            else begin
                selected_data = fixed_data;
            end

            // -------------------------------------------------
            // WRITE
            // -------------------------------------------------

            if (do_write) begin

                req = spi_seq_item::type_id::create("req_write");

                start_item(req);

                if (!req.randomize() with {
                    op == spi_seq_item::SPI_WRITE;
                    addr == selected_addr;
                    wdata == selected_data;
                })
                    `uvm_fatal("SPI_RANDOM",
                        "Failed to randomize SPI WRITE")

                req.spi_clk_period = 40ns;

                finish_item(req);

            end

            // -------------------------------------------------
            // READ
            // -------------------------------------------------

            if (do_read && (!do_write || read_after_write)) begin

                req = spi_seq_item::type_id::create("req_read");

                start_item(req);

                if (!req.randomize() with {
                    op == spi_seq_item::SPI_READ;
                    addr == selected_addr;
                })
                    `uvm_fatal("SPI_RANDOM",
                        "Failed to randomize SPI READ")

                req.spi_clk_period = 40ns;

                finish_item(req);

                // Capture data returned by SPI driver
                last_read_data = req.rdata;

            end

        end

    endtask

endclass

`endif
