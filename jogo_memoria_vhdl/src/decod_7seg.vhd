-- ============================================================================
-- decod_7seg.vhd
-- Decodificador BCD -> 7 segmentos para os displays da DE10-Lite.
-- Saida ativa em nivel baixo, ordem: DP g f e d c b a. 'apaga' = '1' apaga.
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity decod_7seg is
  port (
    valor : in  unsigned(3 downto 0);
    apaga : in  std_logic;
    seg   : out std_logic_vector(7 downto 0)
  );
end entity;

architecture rtl of decod_7seg is
  signal s : std_logic_vector(6 downto 0);
begin
  process (valor)
  begin
    case valor is
      when "0000" => s <= "1000000";  -- 0
      when "0001" => s <= "1111001";  -- 1
      when "0010" => s <= "0100100";  -- 2
      when "0011" => s <= "0110000";  -- 3
      when "0100" => s <= "0011001";  -- 4
      when "0101" => s <= "0010010";  -- 5
      when "0110" => s <= "0000010";  -- 6
      when "0111" => s <= "1111000";  -- 7
      when "1000" => s <= "0000000";  -- 8
      when "1001" => s <= "0010000";  -- 9
      when others => s <= "1111111";  -- apagado
    end case;
  end process;

  seg <= "11111111" when apaga = '1' else ('1' & s);
end architecture;
