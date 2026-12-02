-- ============================================================================
-- pulso_botao.vhd
-- Gera um pulso de 1 ciclo quando o botao (ativo em nivel baixo, ja filtrado)
-- e pressionado. Usado para o KEY1 (iniciar partida).
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;

entity pulso_botao is
  port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    botao_n : in  std_logic;   -- '0' = pressionado
    pulso   : out std_logic
  );
end entity;

architecture rtl of pulso_botao is
  signal ant     : std_logic := '1';
  signal pulso_r : std_logic := '0';
begin
  process (clk)
  begin
    if rising_edge(clk) then
      ant <= botao_n;
      if rst = '1' then
        pulso_r <= '0';
      else
        pulso_r <= ant and (not botao_n);   -- borda de descida = pressionou
      end if;
    end if;
  end process;

  pulso <= pulso_r;
end architecture;
