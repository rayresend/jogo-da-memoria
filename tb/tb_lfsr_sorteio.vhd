-- ============================================================================
-- tb_lfsr_sorteio.vhd
-- Verifica o LFSR de 16 bits: nunca chega a zero, tem periodo de 65535
-- estados e, usando os 4 bits menos significativos, todos os 10 LEDs (0 a 9)
-- podem ser sorteados. Mostra a taxa de aceitacao da amostragem por rejeicao.
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_lfsr_sorteio is
end entity;

architecture sim of tb_lfsr_sorteio is
  constant PERIODO : time := 10 ns;
  constant SEMENTE : std_logic_vector(15 downto 0) := x"ACE1";

  signal clk : std_logic := '0';
  signal q   : std_logic_vector(15 downto 0);
  signal fim : boolean := false;
begin

  dut : entity work.lfsr
    generic map (SEMENTE => SEMENTE)
    port map (clk => clk, q => q);

  gera_clk : process
  begin
    while not fim loop
      clk <= '0'; wait for PERIODO / 2;
      clk <= '1'; wait for PERIODO / 2;
    end loop;
    wait;
  end process;

  verifica : process
    variable erros     : integer := 0;
    variable periodo   : integer := 0;
    variable validos   : integer := 0;
    variable visto     : std_logic_vector(0 to 9) := (others => '0');
    variable nib       : integer;
  begin
    for i in 1 to 70000 loop
      wait until rising_edge(clk);
      wait for 1 ns;
      if q = x"0000" then
        report "FALHA: LFSR chegou a zero" severity error;
        erros := erros + 1;
      end if;
      nib := to_integer(unsigned(q(3 downto 0)));
      if nib <= 9 then
        visto(nib) := '1';
        if i <= 65535 then
          validos := validos + 1;
        end if;
      end if;
      if q = SEMENTE and periodo = 0 then
        periodo := i;
      end if;
    end loop;

    if periodo = 65535 then
      report "OK: periodo do LFSR = 65535 estados (maximo)" severity note;
    else
      report "FALHA: periodo = " & integer'image(periodo) severity error;
      erros := erros + 1;
    end if;

    if visto = "1111111111" then
      report "OK: os 10 LEDs (0 a 9) aparecem no sorteio" severity note;
    else
      report "FALHA: algum LED nunca e sorteado" severity error;
      erros := erros + 1;
    end if;

    -- 10 de cada 16 valores sao aceitos: esperado perto de 40960 em 65535
    report "Valores aceitos (0 a 9) em um periodo: " & integer'image(validos) &
           " de 65535 (esperado ~40960 = 10/16)" severity note;

    report "FIM tb_lfsr_sorteio: " & integer'image(erros) & " falha(s)" severity note;
    fim <= true;
    wait;
  end process;

end architecture;
