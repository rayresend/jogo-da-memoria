-- ============================================================================
-- detector_acionamento.vhd
-- Registra UM acionamento por movimento completo de uma chave (subir e
-- abaixar). Entrada: chaves ja sincronizadas e sem trepidacao (sw_estavel).
-- Saidas: pulso de 1 ciclo (acionamento) e o numero da chave (0 a 9).
-- O acionamento e gerado na QUEDA da chave (levantada -> abaixada).
-- Se duas chaves caem no mesmo ciclo, vale a de menor indice.
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity detector_acionamento is
  port (
    clk            : in  std_logic;
    rst            : in  std_logic;
    sw_estavel     : in  std_logic_vector(9 downto 0);
    acionamento    : out std_logic;
    chave_acionada : out unsigned(3 downto 0)
  );
end entity;

architecture rtl of detector_acionamento is
  signal sw_anterior : std_logic_vector(9 downto 0) := (others => '0');
  signal aci_r       : std_logic := '0';
  signal chave_r     : unsigned(3 downto 0) := (others => '0');
begin
  process (clk)
    variable quedas : std_logic_vector(9 downto 0);
  begin
    if rising_edge(clk) then
      sw_anterior <= sw_estavel;
      if rst = '1' then
        aci_r   <= '0';
        chave_r <= (others => '0');
      else
        aci_r  <= '0';
        quedas := sw_anterior and (not sw_estavel);
        -- laco decrescente: a ultima atribuicao (menor indice) prevalece
        for i in 9 downto 0 loop
          if quedas(i) = '1' then
            aci_r   <= '1';
            chave_r <= to_unsigned(i, 4);
          end if;
        end loop;
      end if;
    end if;
  end process;

  acionamento    <= aci_r;
  chave_acionada <= chave_r;
end architecture;
