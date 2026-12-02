-- ============================================================================
-- display_2dig.vhd
-- Converte um valor binario (0 a 99) em dois digitos decimais e os envia a dois
-- displays de 7 segmentos. 'apaga' = '1' apaga os dois displays.
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity display_2dig is
  port (
    valor   : in  unsigned(6 downto 0);
    apaga   : in  std_logic;
    hex_dez : out std_logic_vector(7 downto 0);
    hex_uni : out std_logic_vector(7 downto 0)
  );
end entity;

architecture rtl of display_2dig is
  signal dez : unsigned(3 downto 0);
  signal uni : unsigned(3 downto 0);
begin
  process (valor)
    variable v : integer range 0 to 127;
    variable d : integer range 0 to 9;
  begin
    v := to_integer(valor);
    if v > 99 then
      v := 99;
    end if;
    d := 0;
    for i in 1 to 9 loop
      if v >= 10 * i then
        d := i;
      end if;
    end loop;
    dez <= to_unsigned(d, 4);
    uni <= to_unsigned(v - 10 * d, 4);
  end process;

  u_dez : entity work.decod_7seg
    port map (valor => dez, apaga => apaga, seg => hex_dez);

  u_uni : entity work.decod_7seg
    port map (valor => uni, apaga => apaga, seg => hex_uni);
end architecture;
