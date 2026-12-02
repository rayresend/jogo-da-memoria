-- ============================================================================
-- tb_entradas.vhd
-- Testa a cadeia sincronizador -> debounce -> detector_acionamento.
-- Verifica que cada movimento completo de chave (subir e abaixar) gera
-- EXATAMENTE um acionamento, mesmo com ruido de contato (trepidacao).
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_entradas is
end entity;

architecture sim of tb_entradas is
  constant PERIODO : time := 10 ns;

  signal clk            : std_logic := '0';
  signal rst            : std_logic := '1';
  signal sw_bruto       : std_logic_vector(9 downto 0) := (others => '0');
  signal sw_sinc        : std_logic_vector(9 downto 0);
  signal sw_estavel     : std_logic_vector(9 downto 0);
  signal acionamento    : std_logic;
  signal chave_acionada : unsigned(3 downto 0);
  signal fim            : boolean := false;
  signal n_pulsos       : integer := 0;
  signal ultima_chave   : integer := -1;
begin

  u_sinc : entity work.sincronizador
    generic map (LARGURA => 10)
    port map (clk => clk, entrada => sw_bruto, saida => sw_sinc);

  u_deb : entity work.debounce
    generic map (LARGURA => 10, CICLOS => 4)
    port map (clk => clk, rst => rst, entrada => sw_sinc, saida => sw_estavel);

  u_det : entity work.detector_acionamento
    port map (clk => clk, rst => rst, sw_estavel => sw_estavel,
              acionamento => acionamento, chave_acionada => chave_acionada);

  gera_clk : process
  begin
    while not fim loop
      clk <= '0'; wait for PERIODO / 2;
      clk <= '1'; wait for PERIODO / 2;
    end loop;
    wait;
  end process;

  -- conta os pulsos de acionamento e guarda a ultima chave
  conta : process (clk)
  begin
    if rising_edge(clk) then
      if acionamento = '1' then
        n_pulsos     <= n_pulsos + 1;
        ultima_chave <= to_integer(chave_acionada);
      end if;
    end if;
  end process;

  estimulo : process
    variable erros : integer := 0;

    procedure ciclos(n : integer) is
    begin
      wait for n * PERIODO;
    end procedure;

    procedure verifica(cond : boolean; msg : string) is
    begin
      if cond then
        report "OK: " & msg severity note;
      else
        report "FALHA: " & msg severity error;
        erros := erros + 1;
      end if;
    end procedure;

    -- sobe a chave com 3 rebotes curtos (1 ciclo) antes de estabilizar
    procedure sobe_com_ruido(i : integer) is
    begin
      for k in 1 to 3 loop
        sw_bruto(i) <= '1'; ciclos(1);
        sw_bruto(i) <= '0'; ciclos(1);
      end loop;
      sw_bruto(i) <= '1';
      ciclos(20);
    end procedure;

    procedure desce_com_ruido(i : integer) is
    begin
      for k in 1 to 3 loop
        sw_bruto(i) <= '0'; ciclos(1);
        sw_bruto(i) <= '1'; ciclos(1);
      end loop;
      sw_bruto(i) <= '0';
      ciclos(20);
    end procedure;
  begin
    rst <= '1'; ciclos(5);
    rst <= '0'; ciclos(5);

    report "A: chave 5 com ruido ao subir e ao descer" severity note;
    sobe_com_ruido(5);
    verifica(n_pulsos = 0, "nenhum acionamento enquanto a chave esta levantada");
    ciclos(100);
    verifica(n_pulsos = 0, "chave mantida levantada nao repete acionamento");
    desce_com_ruido(5);
    verifica(n_pulsos = 1, "um movimento com ruido gera um unico acionamento");
    verifica(ultima_chave = 5, "chave_acionada = 5");

    report "B: chave 2 sem ruido" severity note;
    sw_bruto(2) <= '1'; ciclos(30);
    sw_bruto(2) <= '0'; ciclos(20);
    verifica(n_pulsos = 2, "segundo movimento gera o segundo acionamento");
    verifica(ultima_chave = 2, "chave_acionada = 2");

    report "C: pulso de ruido de 1 ciclo na chave 7 e ignorado" severity note;
    sw_bruto(7) <= '1'; ciclos(1);
    sw_bruto(7) <= '0'; ciclos(20);
    verifica(n_pulsos = 2, "ruido menor que o tempo de debounce nao conta");

    report "D: duas chaves levantadas, baixadas em instantes diferentes" severity note;
    sw_bruto(3) <= '1'; ciclos(20);
    sw_bruto(8) <= '1'; ciclos(20);
    sw_bruto(8) <= '0'; ciclos(20);
    verifica(n_pulsos = 3, "queda da chave 8 gera um acionamento");
    verifica(ultima_chave = 8, "chave_acionada = 8");
    sw_bruto(3) <= '0'; ciclos(20);
    verifica(n_pulsos = 4, "queda da chave 3 gera outro acionamento");
    verifica(ultima_chave = 3, "chave_acionada = 3");

    report "FIM tb_entradas: " & integer'image(erros) & " falha(s)" severity note;
    fim <= true;
    wait;
  end process;

end architecture;
