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

        // Registradores utilizados para acompanhar o funcionamento
        // do PLL e do AES.
        bit [31:0] status;
        bit [31:0] pll_status;

        // Evita que o teste fique preso indefinidamente nos polls.
        int timeout;

        // Antes de iniciar a criptografia, precisamos colocar
        // os dados que o AES ira processar na memoria.

        `uvm_info("AES_SEQ", "Preparing input memory data", UVM_MEDIUM)

        mem_seq = mem_sequence_basic::type_id::create("mem_seq");

        // Habilita a escrita
        mem_seq.do_write = 1;

        // Define o primeiro endereco do bloco de memoria.
        mem_seq.base_addr = 0;

        mem_seq.start(p_sequencer.m_mem_sqr);

        `uvm_info("AES_SEQ", "Writing AES key", UVM_MEDIUM)

        spi_seq = spi_sequence_basic::type_id::create("spi_seq");

        // Define que as transacoes SPI serao de escrita.
        spi_seq.do_read = 0;

        for (int i = 0; i < 4; i++) begin

            // KEY0 = endereco 0x00
            // KEY1 = endereco 0x01
            // KEY2 = endereco 0x02
            // KEY3 = endereco 0x03
            spi_seq.test_addr = 6'h00 + i;

            // Monta a chave de 128 bits em quatro palavras:
            // KEY0 = 00010203
            // KEY1 = 04050607
            // KEY2 = 08090A0B
            // KEY3 = 0C0D0E0F
            spi_seq.test_data = 32'h00010203 +
                                (i * 32'h04040404);

            spi_seq.start(p_sequencer.m_spi_sqr);

        end

        // NUM_BLOCKS (0x0A):
        // Informa quantos blocos de 128 bits serao processados.
        // Neste teste, vamos criptografar somente um bloco.

        spi_seq.do_read   = 0;
        spi_seq.test_addr = 6'h0A;
        spi_seq.test_data = 32'd1;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // AES_CONTROL (0x0B):
        // Configuracao inicial do AES.
        // ECB / ENCRYPT / START = 0.
        // Ou seja, configura a operacao sem iniciar o AES ainda.

        spi_seq.do_read   = 0;
        spi_seq.test_addr = 6'h0B;
        spi_seq.test_data = 32'h00000000;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // SYSTEM_CONTROL (0x0E):
        // Escreve 0x02 para habilitar o PLL,
        // mantendo inicialmente o controle da memoria com o USER.

        spi_seq.do_read   = 0;
        spi_seq.test_addr = 6'h0E;
        spi_seq.test_data = 32'h00000002;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // Antes de iniciar o AES, precisamos garantir
        // que o PLL terminou sua inicializacao.

        // PLL_STATUS (0x0F):
        // Bit 0 = PLL_LOCK.
        // Enquanto esse bit for 0, o PLL ainda nao esta pronto.

        `uvm_info("AES_SEQ", "Waiting for PLL lock", UVM_MEDIUM)

        timeout = 0;
        pll_status = 0;

        // Realiza leituras SPI ate PLL_LOCK = 1
        // ou ate atingir o limite de tentativas.
        while (!pll_status[0] && timeout < 1000) begin

            spi_seq.do_read   = 1;
            spi_seq.test_addr = 6'h0F;

            // Le o registrador PLL_STATUS.
            spi_seq.start(p_sequencer.m_spi_sqr);

            // Recupera o valor recebido pela leitura SPI.
            pll_status = spi_seq.read_data;

            timeout++;

        end

        // Se o PLL nao ficar locked dentro do limite,
        // interrompe o teste com erro.
        if (!pll_status[0])
            `uvm_fatal("AES_SEQ", "PLL lock timeout")

        // SYSTEM_CONTROL (0x0E):
        // Escreve 0x03 para manter o PLL habilitado
        // e selecionar o AES como dono da memoria.

        // O AES precisa controlar a memoria para ler
        // os dados de entrada e escrever os resultados.

        spi_seq.do_read   = 0;
        spi_seq.test_addr = 6'h0E;
        spi_seq.test_data = 32'h00000003;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // AES_CONTROL (0x0B):
        // Escreve 0x01 para ativar o bit START.
        // A partir daqui, o DUT inicia o processamento AES.

        `uvm_info("AES_SEQ", "Starting AES operation", UVM_MEDIUM)

        spi_seq.do_read   = 0;
        spi_seq.test_addr = 6'h0B;
        spi_seq.test_data = 32'h00000001;

        spi_seq.start(p_sequencer.m_spi_sqr);

        // AES_STATUS (0x0C):
        //
        // Bit 0       = BUSY
        // Bit 1       = DONE
        // Bit 2       = ERROR
        // Bits [11:3] = BLOCKS_DONE
        //
        // Ficamos lendo o registrador ate DONE = 1.

        timeout = 0;
        status  = 0;

        while (!status[1] && timeout < 1000) begin

            // Configura uma leitura do AES_STATUS.
            spi_seq.do_read   = 1;
            spi_seq.test_addr = 6'h0C;

            spi_seq.start(p_sequencer.m_spi_sqr);

            // Guarda o valor retornado pelo registrador.
            status = spi_seq.read_data;

            if (status[2])
                `uvm_fatal("AES_SEQ", "AES reported ERROR")

            timeout++;

        end


        // Se DONE nao foi ativado dentro do limite,
        // significa que a operacao nao terminou a tempo.
        if (!status[1])
            `uvm_fatal("AES_SEQ", "AES operation timeout")


        // Depois de DONE, BUSY deve estar em 0.
        if (status[0])
            `uvm_fatal("AES_SEQ", "AES still BUSY after DONE")


        // Confirma que exatamente um bloco foi processado.
        if (status[11:3] != 9'd1)
            `uvm_fatal("AES_SEQ", "Incorrect BLOCKS_DONE value")

        // A operacao AES terminou.
        // Agora devolvemos o controle da memoria ao USER
        // para que o testbench possa ler os dados criptografados.

        // SYSTEM_CONTROL = 0x02:
        // PLL habilitado + USER controla a memoria.

        spi_seq.do_read   = 0;
        spi_seq.test_addr = 6'h0E;
        spi_seq.test_data = 32'h00000002;

        spi_seq.start(p_sequencer.m_spi_sqr);

        `uvm_info("AES_SEQ", "Reading AES output from memory", UVM_MEDIUM)

        mem_seq.do_write = 0;

        // Le os quatro enderecos que contem o resultado AES.
        mem_seq.start(p_sequencer.m_mem_sqr);

        `uvm_info("AES_SEQ", "AES basic sequence completed", UVM_LOW)

    endtask

endclass

`endif