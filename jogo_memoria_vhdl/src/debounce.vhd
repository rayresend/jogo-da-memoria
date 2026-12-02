-- ============================================================================
-- debounce.vhd
-- Filtro anti-trepidacao: a saida so muda quando a entrada permanece diferente
-- da saida por CICLOS ciclos de clock consecutivos (10 ms a 50 MHz = 500000).
-- Um contador independente por bit.
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;

entity debounce is
  generic (
    LARGURA : positive := 1;
    CICLOS  : positive := 500000
  );
  port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    entrada : in  std_logic_vector(LARGURA - 1 downto 0);
    saida   : out std_logic_vector(LARGURA - 1 downto 0)
  );
end entity;

architecture rtl of debounce is
  type t_cont is array (0 to LARGURA - 1) of integer range 0 to CICLOS;
  signal cont    : t_cont := (others => 0);
  signal estavel : std_logic_vector(LARGURA - 1 downto 0) := (others => '0');
begin
  process (clk)
  begin
    if rising_edge(clk) then
      for i in 0 to LARGURA - 1 loop
        if rst = '1' then
          cont(i)    <= 0;
          estavel(i) <= entrada(i);      -- acompanha a entrada durante o reset
        elsif entrada(i) /= estavel(i) then
          if cont(i) = CICLOS - 1 then   -- diferente por CICLOS ciclos: aceita
            estavel(i) <= entrada(i);
            cont(i)    <= 0;
          else
            cont(i) <= cont(i) + 1;
          end if;
        else
          cont(i) <= 0;                  -- qualquer ruido zera a contagem
        end if;
      end loop;
    end if;
  end process;

  saida <= estavel;
end architecture;
