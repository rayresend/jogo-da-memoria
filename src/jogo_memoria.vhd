-- ============================================================================
-- jogo_memoria.vhd  (modulo de topo)
-- Jogo da Memoria (estilo Genius) para a FPGA DE10-Lite.
--
--  Entradas : MAX10_CLK1_50 (50 MHz), KEY0 (reset), KEY1 (iniciar), SW9..SW0
--  Saidas   : LEDR9..LEDR0, HEX5-HEX4 (nivel), HEX3-HEX2 (recorde),
--             HEX1-HEX0 (tempo restante)
--
-- Generics (para simulacao e desenvolvimento incremental):
--   CLK_HZ     : frequencia do clock (50000000 na placa)
--   DEB_CICLOS : ciclos de estabilidade do debounce (500000 = 10 ms a 50 MHz)
--   MAX_NIVEL  : numero de passos para vencer (25 no jogo final)
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity jogo_memoria is
  generic (
    CLK_HZ     : positive := 50000000;
    DEB_CICLOS : positive := 500000;
    MAX_NIVEL  : positive := 25
  );
  port (
    MAX10_CLK1_50 : in  std_logic;
    KEY           : in  std_logic_vector(1 downto 0);
    SW            : in  std_logic_vector(9 downto 0);
    LEDR          : out std_logic_vector(9 downto 0);
    HEX0          : out std_logic_vector(7 downto 0);
    HEX1          : out std_logic_vector(7 downto 0);
    HEX2          : out std_logic_vector(7 downto 0);
    HEX3          : out std_logic_vector(7 downto 0);
    HEX4          : out std_logic_vector(7 downto 0);
    HEX5          : out std_logic_vector(7 downto 0)
  );
end entity;

architecture rtl of jogo_memoria is

  signal clk      : std_logic;

  -- reset: KEY0 (ativo em baixo) sincronizado; ativo em '1' internamente.
  -- Os valores iniciais '1' mantem o projeto em reset na energizacao.
  signal rst_meta : std_logic := '1';
  signal rst      : std_logic := '1';

  -- entradas: bit 10 = KEY1, bits 9..0 = SW
  signal entrada_bruta   : std_logic_vector(10 downto 0);
  signal entrada_sinc    : std_logic_vector(10 downto 0);
  signal entrada_estavel : std_logic_vector(10 downto 0);
  signal sw_estavel      : std_logic_vector(9 downto 0);
  signal key1_estavel_n  : std_logic;

  signal acionamento    : std_logic;
  signal chave_acionada : unsigned(3 downto 0);
  signal pulso_key1     : std_logic;
  signal lfsr_q         : std_logic_vector(15 downto 0);
  signal tick_1s        : std_logic;
  signal zera_tick      : std_logic;

  signal ledr_i       : std_logic_vector(9 downto 0);
  signal nivel        : unsigned(6 downto 0);
  signal recorde      : unsigned(6 downto 0);
  signal segundos     : unsigned(6 downto 0);
  signal mostra_tempo : std_logic;
  signal apaga_tempo  : std_logic;

begin

  clk <= MAX10_CLK1_50;

  ----------------------------------------------------------------------------
  -- Reset sincronizado (2 flip-flops)
  ----------------------------------------------------------------------------
  process (clk)
  begin
    if rising_edge(clk) then
      rst_meta <= not KEY(0);
      rst      <= rst_meta;
    end if;
  end process;

  ----------------------------------------------------------------------------
  -- Entradas mecanicas: sincronizacao + debounce
  ----------------------------------------------------------------------------
  entrada_bruta <= KEY(1) & SW;

  u_sinc : entity work.sincronizador
    generic map (LARGURA => 11)
    port map (clk => clk, entrada => entrada_bruta, saida => entrada_sinc);

  u_deb : entity work.debounce
    generic map (LARGURA => 11, CICLOS => DEB_CICLOS)
    port map (clk => clk, rst => rst, entrada => entrada_sinc,
              saida => entrada_estavel);

  sw_estavel     <= entrada_estavel(9 downto 0);
  key1_estavel_n <= entrada_estavel(10);

  ----------------------------------------------------------------------------
  -- Eventos: acionamento de chave e pulso do KEY1
  ----------------------------------------------------------------------------
  u_det : entity work.detector_acionamento
    port map (clk => clk, rst => rst, sw_estavel => sw_estavel,
              acionamento => acionamento, chave_acionada => chave_acionada);

  u_pulso : entity work.pulso_botao
    port map (clk => clk, rst => rst, botao_n => key1_estavel_n,
              pulso => pulso_key1);

  ----------------------------------------------------------------------------
  -- Gerador pseudoaleatorio e base de tempo
  ----------------------------------------------------------------------------
  u_lfsr : entity work.lfsr
    port map (clk => clk, q => lfsr_q);

  u_tempo : entity work.base_tempo
    generic map (CLK_HZ => CLK_HZ)
    port map (clk => clk, zera => zera_tick, tick_1s => tick_1s);

  ----------------------------------------------------------------------------
  -- Controle do jogo
  ----------------------------------------------------------------------------
  u_fsm : entity work.jogo_fsm
    generic map (CLK_HZ => CLK_HZ, MAX_NIVEL => MAX_NIVEL, SEG_POR_PASSO => 3)
    port map (clk => clk, rst => rst,
              pulso_key1 => pulso_key1,
              acionamento => acionamento,
              chave_acionada => chave_acionada,
              sw_estavel => sw_estavel,
              lfsr_q => lfsr_q,
              tick_1s => tick_1s,
              zera_tick => zera_tick,
              ledr => ledr_i,
              nivel => nivel,
              recorde => recorde,
              segundos_restantes => segundos,
              mostra_tempo => mostra_tempo);

  LEDR        <= ledr_i;
  apaga_tempo <= not mostra_tempo;

  ----------------------------------------------------------------------------
  -- Displays
  ----------------------------------------------------------------------------
  u_disp_nivel : entity work.display_2dig
    port map (valor => nivel, apaga => '0', hex_dez => HEX5, hex_uni => HEX4);

  u_disp_recorde : entity work.display_2dig
    port map (valor => recorde, apaga => '0', hex_dez => HEX3, hex_uni => HEX2);

  u_disp_tempo : entity work.display_2dig
    port map (valor => segundos, apaga => apaga_tempo,
              hex_dez => HEX1, hex_uni => HEX0);

end architecture;
