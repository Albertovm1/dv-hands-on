
`ifndef AES_SEQUENCE_BASIC_SV
`define AES_SEQUENCE_BASIC_SV

class aes_sequence_basic extends uvm_sequence;

    `uvm_object_utils(aes_sequence_basic)

    `uvm_declare_p_sequencer(minisoc_virtual_sequencer)

    function new(string name = "aes_sequence_basic");
        super.new(name);
    endfunction

    task body();

        mem_sequence_basic mem_seq;
        spi_sequence_basic spi_seq;

        bit [31:0] status;
        bit [31:0] pll_status;

        int timeout;

        // -----------------------------------------------------
        // 1. PREPARACAO DA MEMORIA
        // -----------------------------------------------------

        `uvm_info("AES_SEQ", "Preparing input memory data", UVM_MEDIUM)

        mem_seq = mem_sequence_basic::type_id::create("mem_seq");

        mem_seq.do_write = 1;
        mem_seq.base_addr = 0;

        mem_seq.start(p_sequencer.m_mem_sqr);

        // -----------------------------------------------------
        // 2. CONFIGURACAO DA INTERFACE SPI
        // -----------------------------------------------------

        spi_seq = spi_sequence_basic::type_id::create("spi_seq");

        `uvm_info("AES_SEQ", "Configuring AES key", UVM_MEDIUM)

        spi_seq.do_read = 0;

        // KEY0 - KEY3
        for (int i = 0; i < 4; i++) begin

            spi_seq.test_addr = 6'h00 + i;

            spi_seq.test_data = 32'h00010203 +
                                (i * 32'h04040404);

            spi_seq.start(p_sequencer.m_spi_sqr);

        end

        // NUM_BLOCKS = 1
        spi_seq.test_addr = 6'h0A;
        spi_seq.test_data = 32'd1;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // -----------------------------------------------------
        // 3. CONFIGURACAO INICIAL DO AES - ENCRYPTION
        // -----------------------------------------------------

        // AES_CONTROL:
        // START   = 0
        // DECRYPT = 0
        // MODE    = ECB (0)

        spi_seq.do_read = 0;
        spi_seq.test_addr = 6'h0B;
        spi_seq.test_data = 32'h00000000;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // -----------------------------------------------------
        // 4. HABILITACAO DO PLL
        // -----------------------------------------------------

        // SYSTEM_CONTROL:
        // PLL_ENABLE = 1
        // MEM_SEL_AES = 0 (USER)

        spi_seq.test_addr = 6'h0E;
        spi_seq.test_data = 32'h00000002;

        spi_seq.start(p_sequencer.m_spi_sqr);

        `uvm_info("AES_SEQ", "Waiting for PLL lock", UVM_MEDIUM)

        timeout = 0;
        pll_status = 0;

        while (!pll_status[0] && timeout < 1000) begin

            spi_seq.do_read = 1;
            spi_seq.test_addr = 6'h0F;

            spi_seq.start(p_sequencer.m_spi_sqr);

            pll_status = spi_seq.read_data;

            timeout++;

        end

        if (!pll_status[0])
            `uvm_fatal("AES_SEQ", "PLL lock timeout")

        // -----------------------------------------------------
        // 5. TRANSFERENCIA DA MEMORIA PARA O AES
        // -----------------------------------------------------

        // SYSTEM_CONTROL:
        // PLL_ENABLE = 1
        // MEM_SEL_AES = 1

        spi_seq.do_read = 0;
        spi_seq.test_addr = 6'h0E;
        spi_seq.test_data = 32'h00000003;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // -----------------------------------------------------
        // 6. AES ENCRYPTION
        // -----------------------------------------------------

        `uvm_info("AES_SEQ", "Starting AES ENCRYPTION", UVM_MEDIUM)

        // AES_CONTROL:
        // START   = 1
        // DECRYPT = 0
        // MODE    = ECB (0)

        spi_seq.test_addr = 6'h0B;
        spi_seq.test_data = 32'h00000001;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // Aguarda o termino da criptografia.

        timeout = 0;
        status = 0;

        while (!status[1] && timeout < 1000) begin

            spi_seq.do_read = 1;
            spi_seq.test_addr = 6'h0C;

            spi_seq.start(p_sequencer.m_spi_sqr);

            status = spi_seq.read_data;

            if (status[2])
                `uvm_fatal("AES_SEQ", "AES ENCRYPTION ERROR")

            timeout++;

        end

        if (!status[1])
            `uvm_fatal("AES_SEQ", "AES ENCRYPTION timeout")

        if (status[0])
            `uvm_fatal("AES_SEQ", "AES still BUSY after ENCRYPTION")

        if (status[11:3] != 9'd1)
            `uvm_fatal("AES_SEQ", "Incorrect ENCRYPTION BLOCKS_DONE")

        `uvm_info("AES_SEQ", "AES ENCRYPTION completed", UVM_MEDIUM)

        // -----------------------------------------------------
        // 7. AES DECRYPTION
        // -----------------------------------------------------

        `uvm_info("AES_SEQ", "Starting AES DECRYPTION", UVM_MEDIUM)

        // IMPORTANTE:
        // A memoria continua sob controle do AES.
        // Portanto, o ciphertext produzido anteriormente
        // permanece disponivel para a descriptografia.

        // AES_CONTROL:
        // START   = 0
        // DECRYPT = 1
        // MODE    = ECB (0)

        spi_seq.do_read = 0;
        spi_seq.test_addr = 6'h0B;
        spi_seq.test_data = 32'h00000002;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // Inicia a descriptografia.
        // START   = 1
        // DECRYPT = 1
        // MODE    = ECB (0)

        spi_seq.test_addr = 6'h0B;
        spi_seq.test_data = 32'h00000003;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // Aguarda o termino da descriptografia.

        timeout = 0;
        status = 0;

        while (!status[1] && timeout < 1000) begin

            spi_seq.do_read = 1;
            spi_seq.test_addr = 6'h0C;

            spi_seq.start(p_sequencer.m_spi_sqr);

            status = spi_seq.read_data;

            if (status[2])
                `uvm_fatal("AES_SEQ", "AES DECRYPTION ERROR")

            timeout++;

        end

        if (!status[1])
            `uvm_fatal("AES_SEQ", "AES DECRYPTION timeout")

        if (status[0])
            `uvm_fatal("AES_SEQ", "AES still BUSY after DECRYPTION")

        if (status[11:3] != 9'd1)
            `uvm_fatal("AES_SEQ", "Incorrect DECRYPTION BLOCKS_DONE")

        `uvm_info("AES_SEQ", "AES DECRYPTION completed", UVM_MEDIUM)

        // -----------------------------------------------------
        // 8. DEVOLVE A MEMORIA PARA O USER
        // -----------------------------------------------------

        spi_seq.do_read = 0;
        spi_seq.test_addr = 6'h0E;
        spi_seq.test_data = 32'h00000002;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // -----------------------------------------------------
        // 9. LEITURA DO RESULTADO FINAL
        // -----------------------------------------------------

        `uvm_info("AES_SEQ", "Reading decrypted data from memory", UVM_MEDIUM)

        mem_seq.do_write = 0;
        mem_seq.start(p_sequencer.m_mem_sqr);

        `uvm_info("AES_SEQ",
                  "AES ENCRYPTION + DECRYPTION completed",
                  UVM_LOW)

    endtask

endclass

`endif
