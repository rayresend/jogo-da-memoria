-- ============================================================================
-- tb_jogo_memoria.vhd
-- Testbench de sistema do jogo completo (caixa-preta: so usa as portas da
-- placa). Um "jogador virtual" observa os LEDs durante a exibicao da sequencia
-- e responde levantando e abaixando as chaves.
--
-- Escala de tempo: CLK_HZ = 1000, logo 1 "segundo" do jogo = 1000 ciclos.
-- MAX_NIVEL = 3 para a simulacao ficar curta (o projeto final usa 25).
--
-- Cenarios:
--   T1  reset e estado inicial; chaves fora de hora sao ignoradas
--   T2  resposta errada no nivel 2 -> erro, volta ao inicio, recorde = 2
--   T3  tempo esgotado no nivel 1 -> erro; contagem regressiva 3,2,1,0
--   T4  KEY1 ignorado durante o jogo; ruido de chave conta como 1 resposta;
--       acerto sobe de nivel e a sequencia anterior e preservada
--   T5  reset (KEY0) no meio da partida zera tudo, inclusive o recorde
--   T6  vitoria ao completar MAX_NIVEL niveis
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_jogo_memoria is
end entity;

architecture sim of tb_jogo_memoria is
  constant PERIODO    : time     := 10 ns;
  constant CLK_HZ_SIM : positive := 1000;
  constant NIVEL_MAX  : positive := 3;

  signal clk  : std_logic := '0';
  signal KEY  : std_logic_vector(1 downto 0) := "11";
  signal SW   : std_logic_vector(9 downto 0) := (others => '0');
  signal LEDR : std_logic_vector(9 downto 0);
  signal HEX0, HEX1, HEX2, HEX3, HEX4, HEX5 : std_logic_vector(7 downto 0);
  signal fim  : boolean := false;

  constant LED_ZERO  : std_logic_vector(9 downto 0) := (others => '0');
  constant LED_TODOS : std_logic_vector(9 downto 0) := (others => '1');
  constant APAGADO   : std_logic_vector(7 downto 0) := (others => '1');

  type t_seq is array (0 to 24) of integer;

  -- digito de 7 segmentos (ativo em baixo) -> valor 0 a 9; -1 se apagado
  function seg_para_int(s : std_logic_vector(7 downto 0)) return integer is
  begin
    if    s(6 downto 0) = "1000000" then return 0;
    elsif s(6 downto 0) = "1111001" then return 1;
    elsif s(6 downto 0) = "0100100" then return 2;
    elsif s(6 downto 0) = "0110000" then return 3;
    elsif s(6 downto 0) = "0011001" then return 4;
    elsif s(6 downto 0) = "0010010" then return 5;
    elsif s(6 downto 0) = "0000010" then return 6;
    elsif s(6 downto 0) = "1111000" then return 7;
    elsif s(6 downto 0) = "0000000" then return 8;
    elsif s(6 downto 0) = "0010000" then return 9;
    else  return -1;
    end if;
  end function;

  -- dois displays (dezena, unidade) -> valor 0 a 99; -1 se apagado
  function valor2(d, u : std_logic_vector(7 downto 0)) return integer is
  begin
    if seg_para_int(d) < 0 or seg_para_int(u) < 0 then
      return -1;
    end if;
    return 10 * seg_para_int(d) + seg_para_int(u);
  end function;

  -- indice do unico LED aceso; -1 se nenhum ou mais de um
  function indice_one_hot(v : std_logic_vector(9 downto 0)) return integer is
    variable n : integer := 0;
    variable r : integer := -1;
  begin
    for i in 0 to 9 loop
      if v(i) = '1' then
        n := n + 1;
        r := i;
      end if;
    end loop;
    if n /= 1 then
      return -1;
    end if;
    return r;
  end function;

begin

  dut : entity work.jogo_memoria
    generic map (CLK_HZ => CLK_HZ_SIM, DEB_CICLOS => 4, MAX_NIVEL => NIVEL_MAX)
    port map (MAX10_CLK1_50 => clk, KEY => KEY, SW => SW, LEDR => LEDR,
              HEX0 => HEX0, HEX1 => HEX1, HEX2 => HEX2,
              HEX3 => HEX3, HEX4 => HEX4, HEX5 => HEX5);

  gera_clk : process
  begin
    while not fim loop
      clk <= '0'; wait for PERIODO / 2;
      clk <= '1'; wait for PERIODO / 2;
    end loop;
    wait;
  end process;

  estimulo : process
    variable erros : integer := 0;
    variable a0, b0, b1, c0, idx, idx2 : integer;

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

    procedure pressiona_key1 is
    begin
      KEY(1) <= '0'; ciclos(20);
      KEY(1) <= '1'; ciclos(20);
    end procedure;

    procedure reset_key0 is
    begin
      KEY(0) <= '0'; ciclos(10);
      KEY(0) <= '1'; ciclos(10);
    end procedure;

    -- espera um LED acender e apagar; devolve o numero do LED
    procedure captura_passo(variable r : out integer) is
    begin
      if LEDR = LED_ZERO then
        wait until LEDR /= LED_ZERO;
      end if;
      r := indice_one_hot(LEDR);
      verifica(r >= 0, "exibicao: exatamente um LED aceso por passo");
      wait until LEDR = LED_ZERO;
    end procedure;

    -- espera o inicio da fase de resposta (display de tempo ligado)
    procedure espera_resposta is
    begin
      if HEX1 = APAGADO then
        wait until HEX1 /= APAGADO;
      end if;
      wait for 1 ns;
    end procedure;

    procedure responde(i : integer) is
    begin
      SW(i) <= '1'; ciclos(20);
      verifica(LEDR(i) = '1', "LED acende enquanto a chave esta levantada");
      SW(i) <= '0'; ciclos(20);
    end procedure;

    -- um movimento de chave com ruido de contato
    procedure chave_com_ruido(i : integer) is
    begin
      for k in 1 to 3 loop
        SW(i) <= '1'; ciclos(1);
        SW(i) <= '0'; ciclos(1);
      end loop;
      SW(i) <= '1'; ciclos(20);
      for k in 1 to 3 loop
        SW(i) <= '0'; ciclos(1);
        SW(i) <= '1'; ciclos(1);
      end loop;
      SW(i) <= '0'; ciclos(20);
    end procedure;

    procedure espera_erro is
    begin
      if LEDR /= LED_TODOS then
        wait until LEDR = LED_TODOS for 60 us;
      end if;
      wait for 1 ns;
      verifica(LEDR = LED_TODOS, "erro: todos os LEDs acesos");
    end procedure;

    procedure espera_idle is
    begin
      if valor2(HEX5, HEX4) /= 0 then
        wait until valor2(HEX5, HEX4) = 0 for 200 us;
      end if;
      wait for 1 ns;
      verifica(valor2(HEX5, HEX4) = 0, "fim de jogo: nivel volta a 00");
      verifica(LEDR = LED_ZERO, "fim de jogo: LEDs apagados (estado inicial)");
    end procedure;

    -- joga corretamente do nivel 1 ate o nivel 'alvo'
    procedure joga_correto(alvo : integer) is
      variable seq : t_seq;
      variable x   : integer;
    begin
      pressiona_key1;
      for n in 1 to alvo loop
        for k in 0 to n - 1 loop
          captura_passo(x);
          if k < n - 1 then
            verifica(x = seq(k), "sequencia anterior preservada ao subir de nivel");
          end if;
          seq(k) := x;
        end loop;
        verifica(valor2(HEX5, HEX4) = n, "display de nivel mostra o nivel atual");
        espera_resposta;
        verifica(valor2(HEX1, HEX0) = 3 * n, "tempo inicial = 3 s por passo");
        for k in 0 to n - 1 loop
          responde(seq(k));
        end loop;
      end loop;
    end procedure;

  begin
    ----------------------------------------------------------------------
    report "T1: reset e estado inicial" severity note;
    ciclos(10);
    reset_key0;
    verifica(LEDR = LED_ZERO, "inicio: LEDs apagados");
    verifica(valor2(HEX5, HEX4) = 0, "inicio: nivel 00");
    verifica(valor2(HEX3, HEX2) = 0, "inicio: recorde 00");
    verifica(HEX1 = APAGADO and HEX0 = APAGADO, "inicio: display de tempo apagado");
    SW <= "1010101010"; ciclos(20);
    SW <= (others => '0'); ciclos(20);
    verifica(LEDR = LED_ZERO and valor2(HEX5, HEX4) = 0,
             "chaves mexidas fora da fase de resposta sao ignoradas");

    ----------------------------------------------------------------------
    report "T2: resposta errada no nivel 2" severity note;
    pressiona_key1;
    captura_passo(a0);                       -- nivel 1
    espera_resposta;
    responde(a0);
    captura_passo(b0);                       -- nivel 2
    captura_passo(b1);
    verifica(b0 = a0, "nivel 2 comeca com o passo do nivel 1");
    espera_resposta;
    responde(b0);
    responde((b1 + 1) mod 10);               -- segundo passo errado
    espera_erro;
    espera_idle;
    verifica(valor2(HEX3, HEX2) = 2, "recorde = 2 (maior nivel alcancado)");
    verifica(HEX1 = APAGADO, "display de tempo apagado apos o erro");

    ----------------------------------------------------------------------
    report "T3: tempo esgotado no nivel 1" severity note;
    pressiona_key1;
    captura_passo(c0);
    espera_resposta;
    verifica(valor2(HEX1, HEX0) = 3, "contagem regressiva comeca em 03");
    wait for 10500 ns;                       -- 1,05 "segundo"
    verifica(valor2(HEX1, HEX0) = 2, "contagem regressiva: 02 apos 1 s");
    espera_erro;                             -- sem responder
    verifica(valor2(HEX1, HEX0) = 0, "contagem regressiva chegou a 00");
    espera_idle;
    verifica(valor2(HEX3, HEX2) = 2, "recorde mantido entre partidas");

    ----------------------------------------------------------------------
    report "T4: KEY1 ignorado, ruido de chave e subida de nivel" severity note;
    pressiona_key1;
    captura_passo(a0);                       -- nivel 1
    espera_resposta;
    responde(a0);
    captura_passo(b0);                       -- nivel 2
    captura_passo(b1);
    espera_resposta;
    pressiona_key1;                          -- KEY1 durante a resposta
    verifica(valor2(HEX5, HEX4) = 2, "KEY1 ignorado: nivel continua 02");
    verifica(HEX1 /= APAGADO, "KEY1 ignorado: continua na fase de resposta");
    chave_com_ruido(b0);                     -- 1 movimento com ruido
    verifica(LEDR = LED_ZERO and HEX1 /= APAGADO,
             "ruido: contou so 1 resposta (ainda aguardando o 2o passo)");
    responde(b1);
    captura_passo(c0);                       -- nivel 3 iniciou
    verifica(valor2(HEX5, HEX4) = 3, "acerto: avancou para o nivel 3");
    verifica(valor2(HEX3, HEX2) = 3, "recorde acompanha o nivel alcancado");

    ----------------------------------------------------------------------
    report "T5: reset no meio da partida" severity note;
    reset_key0;
    ciclos(5);
    verifica(LEDR = LED_ZERO, "reset: LEDs apagados");
    verifica(valor2(HEX5, HEX4) = 0, "reset: nivel 00");
    verifica(valor2(HEX3, HEX2) = 0, "reset: recorde 00");
    verifica(HEX1 = APAGADO, "reset: tempo apagado");

    ----------------------------------------------------------------------
    report "T6: vitoria ao completar o nivel maximo" severity note;
    joga_correto(NIVEL_MAX);
    if LEDR = LED_ZERO then
      wait until LEDR /= LED_ZERO;
    end if;
    idx := indice_one_hot(LEDR);
    verifica(idx >= 0, "vitoria: animacao com um LED aceso");
    wait on LEDR;
    idx2 := indice_one_hot(LEDR);
    verifica(idx2 = (idx + 1) mod 10, "vitoria: o LED aceso avanca em sequencia");
    espera_idle;
    verifica(valor2(HEX3, HEX2) = NIVEL_MAX, "recorde = nivel maximo apos vencer");

    ----------------------------------------------------------------------
    report "FIM tb_jogo_memoria: " & integer'image(erros) & " falha(s)" severity note;
    fim <= true;
    wait;
  end process;

end architecture;
