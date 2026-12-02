-- ============================================================================
-- memoria_passos.vhd
-- Banco de registradores PROFUNDIDADE x 4 bits (escrita sincrona, leitura
-- combinacional). Usado duas vezes: sequencia sorteada e resposta do jogador.
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity memoria_passos is
  generic (
    PROFUNDIDADE : positive := 25
  );
  port (
    clk    : in  std_logic;
    rst    : in  std_logic;
    we     : in  std_logic;
    addr_w : in  unsigned(4 downto 0);
    din    : in  unsigned(3 downto 0);
    addr_r : in  unsigned(4 downto 0);
    dout   : out unsigned(3 downto 0)
  );
end entity;

architecture rtl of memoria_passos is
  type t_mem is array (0 to PROFUNDIDADE - 1) of unsigned(3 downto 0);
  signal mem : t_mem := (others => (others => '0'));
begin
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        mem <= (others => (others => '0'));
      elsif we = '1' and to_integer(addr_w) < PROFUNDIDADE then
        mem(to_integer(addr_w)) <= din;
      end if;
    end if;
  end process;

  dout <= mem(to_integer(addr_r)) when to_integer(addr_r) < PROFUNDIDADE
          else (others => '0');
end architecture;
