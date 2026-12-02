-- ============================================================================
-- lfsr.vhd
-- Registrador de deslocamento com realimentacao linear (Fibonacci) de 16 bits.
-- Polinomio x^16 + x^14 + x^13 + x^11 + 1 (maximo: periodo = 65535 estados).
-- Roda livre a cada ciclo de clock; o valor e amostrado pela FSM no instante
-- do sorteio, definido pelo tempo humano (KEY1 / fim da resposta).
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;

entity lfsr is
  generic (
    SEMENTE : std_logic_vector(15 downto 0) := x"ACE1"
  );
  port (
    clk : in  std_logic;
    q   : out std_logic_vector(15 downto 0)
  );
end entity;

architecture rtl of lfsr is
  signal reg : std_logic_vector(15 downto 0) := SEMENTE;
begin
  process (clk)
    variable fb : std_logic;
  begin
    if rising_edge(clk) then
      fb  := reg(15) xor reg(13) xor reg(12) xor reg(10);
      reg <= reg(14 downto 0) & fb;
    end if;
  end process;

  q <= reg;
end architecture;
