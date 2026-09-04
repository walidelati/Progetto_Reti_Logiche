library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_MEMORY is
end tb_MEMORY;

architecture behavior of tb_MEMORY is

    -- DICHIARAZIONE DELLA UUT
    component MEMORY is
        port (
            CLK, RST, CLEAR : in std_logic;
            DIN : in std_logic_vector(7 downto 0);
            PUSH, POP : in std_logic;
            DOUT : out std_logic_vector(7 downto 0);
            ISFULL, ISEMPTY : out std_logic;
            PUSHERROR, POPERROR : out std_logic
        );
    end component;

    -- SEGNALI DI SIMULAZIONE
    signal CLK, CLEAR : std_logic := '0';
    signal RST : std_logic := '1';
    signal DIN : std_logic_vector(7 downto 0) := (others => '0');
    signal PUSH, POP : std_logic := '0';
    
    signal DOUT : std_logic_vector(7 downto 0);
    signal ISFULL, ISEMPTY : std_logic;
    signal PUSHERROR, POPERROR : std_logic;

    -- Costante per il periodo del Clock (10 nanosecondi = 100 MHz)
    constant CLK_PERIOD : time := 10 ns;

begin

    -- Saldatura del chip ai cavi del banco di prova
    UUT: MEMORY port map (
        CLK => CLK, RST => RST, CLEAR => CLEAR,
        DIN => DIN, PUSH => PUSH, POP => POP,
        DOUT => DOUT, ISFULL => ISFULL, ISEMPTY => ISEMPTY,
        PUSHERROR => PUSHERROR, POPERROR => POPERROR
    );

    -- GENERATORE DI CLOCK CONTINUO
    clk_process: process
    begin
        CLK <= '0';
        wait for CLK_PERIOD / 2;
        CLK <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    -- PROCESSO DI STIMOLO
    stimulus: process
    begin
    
        -- FASE 1: RESET ASINCRONO

        RST <= '1';
        wait for 100 ns;
        RST <= '0';
        wait for 2 * CLK_PERIOD;


        -- FASE 2: RIEMPIMENTO TOTALE E CRUSH TEST IN SCRITTURA
        
        -- Aspettiamo un fronte pulito del clock
        wait until falling_edge(CLK);
        
        -- INSERISCO 8 DATI CONSECUTIVI PER RIEMPIRE LA FIFO
        -- Dato 1
        DIN <= x"11"; PUSH <= '1'; wait for CLK_PERIOD; 
        -- Dato 2
        DIN <= x"22"; PUSH <= '1'; wait for CLK_PERIOD;
        -- Dato 3
        DIN <= x"33"; PUSH <= '1'; wait for CLK_PERIOD;
        -- Dato 4
        DIN <= x"44"; PUSH <= '1'; wait for CLK_PERIOD;
        -- Dato 5
        DIN <= x"55"; PUSH <= '1'; wait for CLK_PERIOD;
        -- Dato 6
        DIN <= x"66"; PUSH <= '1'; wait for CLK_PERIOD;
        -- Dato 7
        DIN <= x"77"; PUSH <= '1'; wait for CLK_PERIOD;
        -- Dato 8
        DIN <= x"88"; PUSH <= '1'; wait for CLK_PERIOD;
        
        PUSH <= '0'; -- Spegniamo il push alla fine
        DIN  <= (others => '0');
        wait for 3 * CLK_PERIOD; -- Aspetto propagazione ISFULL = '1'

        -- CRASH TEST SCRITTURA: Coda piena, provo a inserire 0x99
        DIN <= x"99";
        PUSH <= '1';
        wait for CLK_PERIOD;
        PUSH <= '0';
        wait for 4 * CLK_PERIOD; -- Devo vedere PUSHERROR andare a '1' poi tornare a '0'


        -- FASE 3: SVUOTAMENTO TOTALE E CRUSH TEST IN LETTURA

       -- Svuotamento totale manuale (8 colpi di POP)
        -- Leggo il 1°
        POP <= '1'; wait for CLK_PERIOD; POP <= '0'; wait for CLK_PERIOD;
        -- Leggo il 2°
        POP <= '1'; wait for CLK_PERIOD; POP <= '0'; wait for CLK_PERIOD;
        -- Leggo il 3°
        POP <= '1'; wait for CLK_PERIOD; POP <= '0'; wait for CLK_PERIOD;
        -- Leggo il 4°
        POP <= '1'; wait for CLK_PERIOD; POP <= '0'; wait for CLK_PERIOD;
        -- Leggo il 5°
        POP <= '1'; wait for CLK_PERIOD; POP <= '0'; wait for CLK_PERIOD;
        -- Leggo il 6°
        POP <= '1'; wait for CLK_PERIOD; POP <= '0'; wait for CLK_PERIOD;
        -- Leggo il 7°
        POP <= '1'; wait for CLK_PERIOD; POP <= '0'; wait for CLK_PERIOD;
        -- Leggo l' 8°
        POP <= '1'; wait for CLK_PERIOD; POP <= '0'; wait for CLK_PERIOD; 
        
        wait for 3 * CLK_PERIOD; -- Aspetto propagazione ISEMPTY = '1'

        -- CRASH TEST LETTURA: Coda vuota, provo a leggere ancora
        POP <= '1';
        wait for CLK_PERIOD;
        POP <= '0';
        wait for 4 * CLK_PERIOD; -- Aspetto di vedere POPERROR scattare a '1'


        -- FASE 4: TEST CONCORRENTI (PUSH e POP Insieme)
        
        -- CASO A: Memoria vuota
        DIN <= x"AA";
        PUSH <= '1'; POP <= '1';
        wait for CLK_PERIOD;
        PUSH <= '0'; POP <= '0';
        wait for 4 * CLK_PERIOD; -- Mi aspetto PUSH valido, ma POPERROR=1
        
        -- CASO B: Memoria a metà (c'è dentro 1 dato, 0xAA)
        DIN <= x"BB";
        PUSH <= '1'; POP <= '1';
        wait for CLK_PERIOD;
        PUSH <= '0'; POP <= '0';
        wait for 4 * CLK_PERIOD; -- Mi aspetto che escano 0xAA ed entri 0xBB, zero errori

        -- CASO C: Memoria piena
        -- Riempio i 7 posti
        DIN <= x"C1"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0'; wait for CLK_PERIOD;
        DIN <= x"C2"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0'; wait for CLK_PERIOD;
        DIN <= x"C3"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0'; wait for CLK_PERIOD;
        DIN <= x"C4"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0'; wait for CLK_PERIOD;
        DIN <= x"C5"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0'; wait for CLK_PERIOD;
        DIN <= x"C6"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0'; wait for CLK_PERIOD;
        DIN <= x"C7"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0'; wait for CLK_PERIOD;
        
        wait for 3 * CLK_PERIOD; -- Aspetto che scatti ISFULL = '1'
        
        -- Ora è piena, provo concorrente
        DIN <= x"DD";
        PUSH <= '1'; POP <= '1';
        wait for CLK_PERIOD;
        PUSH <= '0'; POP <= '0';
        wait for 4 * CLK_PERIOD; -- Mi aspetto POP valido, ma PUSHERROR=1


        -- FASE 5 : PUSH E POP ALTERNATI SENZA PAUSE
        
        -- Svuoto la memoria
        CLEAR <= '1'; wait for CLK_PERIOD; CLEAR <= '0'; wait for 2 * CLK_PERIOD;

        DIN <= x"C3"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0';
        POP <= '1'; wait for CLK_PERIOD; POP <= '0';
        DIN <= x"D4"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0';
        POP <= '1'; wait for CLK_PERIOD; POP <= '0';
        wait for 4 * CLK_PERIOD; -- I puntatori wr_ptr e rd_ptr devono inseguirsi fluidamente senza errori.

        
        -- FASE 6: INTERRUZIONI CON: CLEAR e RST
        
        -- SVUOTO UN PO LA MEMORIA PER NON AVERLA FULL
        POP <= '1'; wait for 2 * CLK_PERIOD; POP <= '0'; wait for 4 * CLK_PERIOD;
        
        -- INTERRUZIONE SINCRONA (CLEAR) DURANTE UN PUSH
        DIN <= x"EE";
        PUSH <= '1'; CLEAR <= '1';
        wait for CLK_PERIOD;
        PUSH <= '0'; CLEAR <= '0';
        wait for 4 * CLK_PERIOD; -- Il PUSH deve essere ignorato, la FIFO deve essere azzerata.
        
        -- Interruzione Asincrona (RST) improvvisa
        DIN <= x"FF";
        PUSH <= '1'; 
        wait for 3 ns; -- Colpo non allineato al clock!
        RST <= '1';
        wait for 20 ns; 
        RST <= '0'; PUSH <= '0';
        wait for 4 * CLK_PERIOD; -- Il circuito muore all'istante e si sveglia vuoto.


        -- FASE 7: CASI LIMITE ESTREMI (STRESS TEST FINALE)
        
        -- Svuoto tutto per sicurezza prima di iniziare
        CLEAR <= '1'; wait for CLK_PERIOD; CLEAR <= '0'; wait for 2 * CLK_PERIOD;

        -- TEST 1: CLEAR durante un POP
        -- Scrivo un dato valido
        DIN <= x"A1"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0'; wait for CLK_PERIOD;
        -- Tento di leggerlo (POP) ma contemporaneamente arriva un CLEAR
        POP <= '1'; CLEAR <= '1';
        wait for CLK_PERIOD;
        POP <= '0'; CLEAR <= '0';
        wait for 4 * CLK_PERIOD; -- Il CLEAR ha priorità: DOUT non deve mostrare il dato e ISEMPTY deve essere '1'.

        -- TEST 2: RESET DURANTE UNA POP
        -- Scrivo un dato da leggere
        DIN <= x"77"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0';
        wait for 2 * CLK_PERIOD;
        
        -- Inizio a leggere
        POP <= '1';
        wait for 3 ns; -- Reset asincrono disallineato a inizio lettura
        RST <= '1';
        wait for 20 ns; 
        RST <= '0'; POP <= '0';
        wait for 4 * CLK_PERIOD; -- DOUT muore a zero istantaneamente. ISEMPTY torna a '1', nessun errore scatta.

        -- TEST 3: CONFLITTO TOTALE (PUSH + POP + CLEAR simultanei)
        DIN <= x"B2";
        PUSH <= '1'; POP <= '1'; CLEAR <= '1';
        wait for CLK_PERIOD;
        PUSH <= '0'; POP <= '0'; CLEAR <= '0';
        wait for 4 * CLK_PERIOD; -- Il CLEAR domina: nessun dato scritto, nessun dato letto, coda vuota.

        -- TEST 4: RESET ASINCRONO (RST) DURANTE CAOS TOTALE (PUSH + POP)
        -- Riempio parzialmente la memoria
        DIN <= x"E5"; PUSH <= '1'; wait for CLK_PERIOD; PUSH <= '0';
        -- Scateno il caos
        DIN <= x"F6";
        PUSH <= '1'; POP <= '1';
        wait for 4 ns; -- Colpo disallineato a tradimento
        RST <= '1';
        wait for 15 ns; 
        RST <= '0'; PUSH <= '0'; POP <= '0';
        wait for 4 * CLK_PERIOD; -- Il sistema deve zittirsi all'istante, resettare DOUT, azzerare gli errori e svuotarsi.
       
       
        -- FINE SIMULAZIONE

        assert false report "SIMULAZIONE COMPLETATA CON SUCCESSO!" severity failure;
        
    end process;

end behavior;
