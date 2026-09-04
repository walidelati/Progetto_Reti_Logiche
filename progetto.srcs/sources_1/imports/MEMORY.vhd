library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity MEMORY is
    port (
        -- PORTE DI INGRESSO
        CLK : in std_logic;
        RST : in std_logic;
        CLEAR : in std_logic;
        DIN : in std_logic_vector(7 downto 0);
        PUSH : in std_logic;
        POP : in std_logic;
        
        -- PORTE DI USCITA
        DOUT : out std_logic_vector(7 downto 0);
        ISFULL : out std_logic;
        ISEMPTY : out std_logic;
        PUSHERROR : out std_logic;
        POPERROR : out std_logic
    );
end MEMORY;

architecture structural of MEMORY is

    -- Componenti usati
    component reg_n is
        generic (N : integer := 8);
        port (clk, rst, clr, en : in std_logic; d : in std_logic_vector(N-1 downto 0); q : out std_logic_vector(N-1 downto 0));
    end component;
    component adder_n is
        generic (N : integer := 8);
        port (a, b : in std_logic_vector(N-1 downto 0); cin : in std_logic; sum : out std_logic_vector(N-1 downto 0); cout : out std_logic);
    end component;
    component decoder_3_8 is
        port( 
            dec_in:  in  std_logic_vector(2 downto 0);
            dec_out: out std_logic_vector(7 downto 0)
        );
    end component;
    component mux8_1_n is
        generic (N : integer := 8);
        port (d0,d1,d2,d3,d4,d5,d6,d7 : in std_logic_vector(N-1 downto 0); sel : in std_logic_vector(2 downto 0); y : out std_logic_vector(N-1 downto 0));
    end component;

    -- VETTORI DI APPOGGIO PER I PORT MAP
    signal ctrl_in, ctrl_out : std_logic_vector(2 downto 0);
    signal status_in, status_out : std_logic_vector(3 downto 0);

    -- SEGNALI REGISTRATI IN INGRESSO
    signal din_reg : std_logic_vector(7 downto 0);
    signal push_reg : std_logic;
    signal pop_reg : std_logic;
    signal clear_reg : std_logic;

    -- SEGNALI INTERNI DELLA FIFO
    signal wr_ptr, rd_ptr : std_logic_vector(2 downto 0);
    signal wr_ptr_next, rd_ptr_next : std_logic_vector(2 downto 0);
    signal count : std_logic_vector(3 downto 0);
    signal count_next : std_logic_vector(3 downto 0);
    
    -- 8 REGISTRI
    signal dec_raw : std_logic_vector(7 downto 0);
    signal mem_we : std_logic_vector(7 downto 0);
    signal m0,m1,m2,m3,m4,m5,m6,m7 : std_logic_vector(7 downto 0);
    signal mem_dout : std_logic_vector(7 downto 0);
    
    -- LOGICA DI CONTROLLO
    signal isfull_int, isempty_int : std_logic;
    signal push_valid, pop_valid : std_logic;
    signal count_b : std_logic_vector(3 downto 0);
    signal count_cin : std_logic;
    signal pusherror_int, poperror_int : std_logic;
    
    -- SEGNALI DI APPOGGIO
    signal dout_interno : std_logic_vector(7 downto 0);
    signal pusherror_interno : std_logic;
    signal poperror_interno : std_logic;

begin

    -- COMPOSIZIONE VETTORI INGRESSO
    ctrl_in(0) <= PUSH;
    ctrl_in(1) <= POP;
    ctrl_in(2) <= CLEAR;

    -- REGISTRI DI INGRESSO
    in_reg_din: reg_n generic map(8) port map(clk=>CLK, rst=>RST, clr=>'0', en=>'1', d=>DIN, q=>din_reg);
    in_reg_ctrl: reg_n generic map(3) port map(clk=>CLK, rst=>RST, clr=>'0', en=>'1', d=>ctrl_in, q=>ctrl_out);
 
    push_reg <= ctrl_out(0);
    pop_reg <= ctrl_out(1);
    clear_reg <= ctrl_out(2);

    -- LOGICA FIFO
    isfull_int <= '1' when count = "1000" else '0';
    isempty_int <= '1' when count = "0000" else '0';
    
    push_valid <= push_reg and (not isfull_int);
    pop_valid <= pop_reg and (not isempty_int);

    -- ERRORI
    pusherror_int <= push_reg and isfull_int and (not clear_reg);
    poperror_int <= pop_reg and isempty_int and (not clear_reg);

    -- AGGIORNAMENTO PUNTATORI
    adder_wr: adder_n generic map(3) port map(a=>wr_ptr, b=>"000", cin=>push_valid, sum=>wr_ptr_next, cout=>open);
    adder_rd: adder_n generic map(3) port map(a=>rd_ptr, b=>"000", cin=>pop_valid, sum=>rd_ptr_next, cout=>open);
    
    -- REGISTRI PER I PUNTATORI
    reg_wr_ptr: reg_n generic map(3) port map(clk=>CLK, rst=>RST, clr=>clear_reg, en=>push_valid, d=>wr_ptr_next, q=>wr_ptr);
    reg_rd_ptr: reg_n generic map(3) port map(clk=>CLK, rst=>RST, clr=>clear_reg, en=>pop_valid, d=>rd_ptr_next, q=>rd_ptr);

    -- AGGIORNAMENTO DEL CONTATORE
    process(push_valid, pop_valid)
    begin
        if (push_valid = '1' and pop_valid = '0') then
            count_cin <= '1';
            count_b   <= "0000";
        elsif (push_valid = '0' and pop_valid = '1') then
            count_cin <= '0';
            count_b   <= "1111";
        else
            count_cin <= '0';
            count_b <= "0000";
        end if;
    end process;

    -- Sommatore strutturale a 4 bit per il contatore
    adder_count: adder_n generic map(4) port map(a => count, b => count_b, cin => count_cin, sum => count_next, cout => open);
    
    -- Registro del contatore
    reg_count: reg_n generic map(4) port map(clk => CLK, rst => RST, clr => clear_reg, en => '1', d => count_next, q => count );
    
    -- Memoria FIFO Strutturale (Profondità 8)
    write_decoder: decoder_3_8 port map(dec_in => wr_ptr, dec_out => dec_raw);
    
    -- FILTRO DI SICUREZZA
    mem_we(0) <= dec_raw(0) and push_valid;
    mem_we(1) <= dec_raw(1) and push_valid;
    mem_we(2) <= dec_raw(2) and push_valid;
    mem_we(3) <= dec_raw(3) and push_valid;
    mem_we(4) <= dec_raw(4) and push_valid;
    mem_we(5) <= dec_raw(5) and push_valid;
    mem_we(6) <= dec_raw(6) and push_valid;
    mem_we(7) <= dec_raw(7) and push_valid;
    
    -- REGISTRI DI MEMORIA
    reg_mem_0: reg_n generic map(8) port map(clk=>CLK, rst=>RST, clr=>'0', en=>mem_we(0), d=>din_reg, q=>m0);
    reg_mem_1: reg_n generic map(8) port map(clk=>CLK, rst=>RST, clr=>'0', en=>mem_we(1), d=>din_reg, q=>m1);
    reg_mem_2: reg_n generic map(8) port map(clk=>CLK, rst=>RST, clr=>'0', en=>mem_we(2), d=>din_reg, q=>m2);
    reg_mem_3: reg_n generic map(8) port map(clk=>CLK, rst=>RST, clr=>'0', en=>mem_we(3), d=>din_reg, q=>m3);
    reg_mem_4: reg_n generic map(8) port map(clk=>CLK, rst=>RST, clr=>'0', en=>mem_we(4), d=>din_reg, q=>m4);
    reg_mem_5: reg_n generic map(8) port map(clk=>CLK, rst=>RST, clr=>'0', en=>mem_we(5), d=>din_reg, q=>m5);
    reg_mem_6: reg_n generic map(8) port map(clk=>CLK, rst=>RST, clr=>'0', en=>mem_we(6), d=>din_reg, q=>m6);
    reg_mem_7: reg_n generic map(8) port map(clk=>CLK, rst=>RST, clr=>'0', en=>mem_we(7), d=>din_reg, q=>m7);

    read_mux: mux8_1_n generic map(8) port map(d0=>m0, d1=>m1, d2=>m2, d3=>m3, d4=>m4, d5=>m5, d6=>m6, d7=>m7, sel=>rd_ptr, y=>mem_dout);

    -- COMPOSIZIONE VETTORI USCITA
    status_in(0) <= isfull_int;
    status_in(1) <= isempty_int;
    status_in(2) <= pusherror_int;
    status_in(3) <= poperror_int;

    -- REGISTRI DI USCITA
    out_reg_dout: reg_n generic map(8) port map(clk=>CLK, rst=>RST, clr=>clear_reg, en=>pop_valid, d=>mem_dout, q=>dout_interno);
    out_reg_ctrl: reg_n generic map(4) port map(clk=>CLK, rst=>RST, clr=>'0', en=>'1', d=>status_in, q=>status_out);

    -- ISFULL e ISEMPTY
    ISFULL <= status_out(0);
    ISEMPTY <= status_out(1);
    
    -- Gli errori vengono "parcheggiati" sui fili interni
    pusherror_interno <= status_out(2);
    poperror_interno <= status_out(3);

    -- REGISTRO DI ALLINEAMENTO E RESET TOTALE
    pipeline_out: process(CLK, RST)
    begin
        if RST = '1' then
            -- Il reset asincrono azzera tutto istantaneamente
            DOUT <= (others => '0');
            PUSHERROR <= '0';
            POPERROR <= '0';
        elsif rising_edge(CLK) then
            DOUT <= dout_interno;
            PUSHERROR <= pusherror_interno;
            POPERROR <= poperror_interno;
            end if;
    end process;
    
end structural;


