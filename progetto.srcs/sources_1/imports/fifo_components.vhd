library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- COMPONENTI BASE:

-- FLIP-FLOP D
entity dff_1bit is
    port (clk, rst, clr, en, d : in std_logic; q : out std_logic);
end dff_1bit;
architecture hardware of dff_1bit is
begin
    process(clk, rst)
    begin
        if rst = '1' then
            q <= '0';
        elsif rising_edge(clk) then
            if clr = '1' then
                q <= '0';
            elsif en = '1' then
                q <= d;
            end if;
        end if;
    end process;
end hardware;

-- FULL ADDER
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity full_adder_1bit is
    port (a, b, cin : in std_logic; sum, cout : out std_logic);
end full_adder_1bit;
architecture hardware of full_adder_1bit is
begin
    sum <= a xor b xor cin;
    cout <= (a and b) or (cin and (a xor b));
end hardware;

-- MUX2_1
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity mux2_1bit is
    port (a, b, sel : in std_logic; y : out std_logic);
end mux2_1bit;
architecture hardware of mux2_1bit is
begin
    y <= (a and not sel) or (b and sel);
end hardware;

-- ESPANSIONE DEI COMPONENTI A N_BIT
-- FLIP FLOP N_BIT
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity reg_n is
    generic (N : integer := 8);
    port (clk, rst, clr, en : in std_logic; d : in std_logic_vector(N-1 downto 0); q : out std_logic_vector(N-1 downto 0));
end reg_n;
architecture structural of reg_n is
    component dff_1bit is port (clk, rst, clr, en, d : in std_logic; q : out std_logic); end component;
begin
    gen_register: for i in 0 to N-1 generate
        dff_instance: dff_1bit port map (clk=>clk, rst=>rst, clr=>clr, en=>en, d=>d(i), q=>q(i));
    end generate;
end structural;

-- ADDER N_BIT
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity adder_n is
    generic (N : integer := 8);
    port (a, b : in std_logic_vector(N-1 downto 0); cin : in std_logic; sum : out std_logic_vector(N-1 downto 0); cout : out std_logic);
end adder_n;
architecture structural of adder_n is
    component full_adder_1bit is port (a, b, cin : in std_logic; sum, cout : out std_logic); end component;
    signal carry : std_logic_vector(N downto 0);
begin
    carry(0) <= cin;
    gen_adder: for i in 0 to N-1 generate
        fa_instance: full_adder_1bit port map (a=>a(i), b=>b(i), cin=>carry(i), sum=>sum(i), cout=>carry(i+1));
    end generate;
    cout <= carry(N);
end structural;

-- MUX N_BIT
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity mux2_n is
    generic (N : integer := 8);
    port (a, b : in std_logic_vector(N-1 downto 0); sel : in std_logic; y : out std_logic_vector(N-1 downto 0));
end mux2_n;
architecture structural of mux2_n is
    component mux2_1bit is port (a, b, sel : in std_logic; y : out std_logic); end component;
begin
    gen_mux: for i in 0 to N-1 generate
        mux_inst: mux2_1bit port map (a=>a(i), b=>b(i), sel=>sel, y=>y(i));
    end generate;
end structural;

-- DECODER E MUX PER GESTIONE DELLA MEMORIA
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity decoder_3_8 is
    port( 
        dec_in:  in  std_logic_vector(2 downto 0);
        dec_out: out std_logic_vector(7 downto 0)
    );
end decoder_3_8;

architecture rtl of decoder_3_8 is
begin
    
    with dec_in select
        dec_out <= "00000001" when "000",
                   "00000010" when "001",
                   "00000100" when "010",
                   "00001000" when "011",
                   "00010000" when "100",
                   "00100000" when "101",
                   "01000000" when "110",
                   "10000000" when "111",
                   "--------" when others;
                   
end rtl;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity mux8_1_n is
    generic (N : integer := 8);
    port (
        d0, d1, d2, d3, d4, d5, d6, d7 : in std_logic_vector(N-1 downto 0);
        sel : in std_logic_vector(2 downto 0);
        y : out std_logic_vector(N-1 downto 0)
    );
end mux8_1_n;
architecture structural of mux8_1_n is
    component mux2_n is
        generic (N: integer); 
        port(a,b: in std_logic_vector(N-1 downto 0); sel: in std_logic; y: out std_logic_vector(N-1 downto 0));
    end component;
    signal m01, m23, m45, m67, m0123, m4567 : std_logic_vector(N-1 downto 0);
begin
    -- Multiplexer strutturale ad albero per leggere gli 8 registri
    mux_01: mux2_n generic map(N) port map(a=>d0, b=>d1, sel=>sel(0), y=>m01);
    mux_23: mux2_n generic map(N) port map(a=>d2, b=>d3, sel=>sel(0), y=>m23);
    mux_45: mux2_n generic map(N) port map(a=>d4, b=>d5, sel=>sel(0), y=>m45);
    mux_67: mux2_n generic map(N) port map(a=>d6, b=>d7, sel=>sel(0), y=>m67);
    mux_0123: mux2_n generic map(N) port map(a=>m01, b=>m23, sel=>sel(1), y=>m0123);
    mux_4567: mux2_n generic map(N) port map(a=>m45, b=>m67, sel=>sel(1), y=>m4567);
    mux_out: mux2_n generic map(N) port map(a=>m0123, b=>m4567, sel=>sel(2), y=>y);
end structural;



