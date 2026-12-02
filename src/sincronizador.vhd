-- ============================================================================
-- sincronizador.vhd
-- Sincronizador de 2 flip-flops para entradas assincronas (chaves e botoes).
-- Reduz o risco de metaestabilidade ao trazer o sinal para o dominio do clock.
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;

entity sincronizador is
  generic (
    LARGURA : positive := 1
  );
  port (
    clk     : in  std_logic;
    entrada : in  std_logic_vector(LARGURA - 1 downto 0);
    saida   : out std_logic_vector(LARGURA - 1 downto 0)
  );
end entity;

architecture rtl of sincronizador is
  signal ff1 : std_logic_vector(LARGURA - 1 downto 0) := (others => '0');
  signal ff2 : std_logic_vector(LARGURA - 1 downto 0) := (others => '0');
begin
  process (clk)
  begin
    if rising_edge(clk) then
      ff1 <= entrada;
      ff2 <= ff1;
    end if;
  end process;

  saida <= ff2;
end architecture;
