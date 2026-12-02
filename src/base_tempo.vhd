-- ============================================================================
-- base_tempo.vhd
-- Gera um pulso de 1 ciclo a cada segundo (CLK_HZ ciclos de clock).
-- A entrada 'zera' mantem o contador em zero, de modo que a contagem comece
-- exatamente quando 'zera' e desativado (entrada na fase de resposta).
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;

entity base_tempo is
  generic (
    CLK_HZ : positive := 50000000
  );
  port (
    clk     : in  std_logic;
    zera    : in  std_logic;
    tick_1s : out std_logic
  );
end entity;

architecture rtl of base_tempo is
  signal cont   : natural range 0 to CLK_HZ - 1 := 0;
  signal tick_r : std_logic := '0';
begin
  process (clk)
  begin
    if rising_edge(clk) then
      tick_r <= '0';
      if zera = '1' then
        cont <= 0;
      elsif cont = CLK_HZ - 1 then
        cont   <= 0;
        tick_r <= '1';
      else
        cont <= cont + 1;
      end if;
    end if;
  end process;

  tick_1s <= tick_r;
end architecture;
