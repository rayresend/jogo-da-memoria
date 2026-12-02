-- ============================================================================
-- jogo_fsm.vhd
-- Maquina de estados do jogo + contadores/registradores de controle.
--
-- Estados: S_IDLE, S_SORTEIA, S_MOSTRA_ON, S_MOSTRA_OFF, S_RESPOSTA,
--          S_CONFERE, S_ACERTO, S_ERRO, S_VITORIA
--
-- KEY1 (pulso_key1) so inicia a partida (em S_IDLE); nos demais estados e
-- ignorado. A resposta e conferida automaticamente quando o jogador completa
-- o numero de passos da sequencia (qtd_resposta = tamanho_seq).
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity jogo_fsm is
  generic (
    CLK_HZ        : positive := 50000000;  -- frequencia do clock (Hz)
    MAX_NIVEL     : positive := 25;        -- passos para vencer (max. 31)
    SEG_POR_PASSO : positive := 3          -- segundos de resposta por passo (max. 5)
  );
  port (
    clk                : in  std_logic;
    rst                : in  std_logic;
    pulso_key1         : in  std_logic;
    acionamento        : in  std_logic;
    chave_acionada     : in  unsigned(3 downto 0);
    sw_estavel         : in  std_logic_vector(9 downto 0);
    lfsr_q             : in  std_logic_vector(15 downto 0);
    tick_1s            : in  std_logic;
    zera_tick          : out std_logic;
    ledr               : out std_logic_vector(9 downto 0);
    nivel              : out unsigned(6 downto 0);
    recorde            : out unsigned(6 downto 0);
    segundos_restantes : out unsigned(6 downto 0);
    mostra_tempo       : out std_logic
  );
end entity;

architecture rtl of jogo_fsm is

  type t_estado is (S_IDLE, S_SORTEIA, S_MOSTRA_ON, S_MOSTRA_OFF,
                    S_RESPOSTA, S_CONFERE, S_ACERTO, S_ERRO, S_VITORIA);
  signal estado : t_estado := S_IDLE;

  -- duracoes em ciclos de clock
  constant T_ON        : natural := CLK_HZ / 2;      -- LED aceso: 0,5 s
  constant T_OFF       : natural := CLK_HZ / 4;      -- LED apagado: 0,25 s
  constant T_ACERTO    : natural := CLK_HZ;          -- pausa apos acerto: 1 s
  constant T_ERRO      : natural := 3 * CLK_HZ;      -- tela de erro: 3 s
  constant T_VITORIA   : natural := 5 * CLK_HZ;      -- animacao de vitoria: 5 s
  constant T_PISCA     : natural := CLK_HZ / 8;      -- meio periodo do pisca: 125 ms
  constant T_PASSO_VIT : natural := CLK_HZ / 10;     -- passo da animacao: 100 ms

  signal timer_exibicao   : natural range 0 to 5 * CLK_HZ := 0;
  signal timer_aux        : natural range 0 to CLK_HZ := 0;

  signal tamanho_seq      : unsigned(4 downto 0) := (others => '0');  -- nivel atual
  signal qtd_resposta     : unsigned(4 downto 0) := (others => '0');
  signal indice           : unsigned(4 downto 0) := (others => '0');
  signal recorde_r        : unsigned(4 downto 0) := (others => '0');
  signal segundos_r       : unsigned(6 downto 0) := (others => '0');
  signal resposta_correta : std_logic := '0';
  signal pisca            : std_logic := '0';
  signal passo_vit        : natural range 0 to 9 := 0;

  signal sorteio_valido : std_logic;
  signal din_seq        : unsigned(3 downto 0);
  signal we_seq         : std_logic;
  signal we_resp        : std_logic;
  signal seq_dout       : unsigned(3 downto 0);
  signal resp_dout      : unsigned(3 downto 0);

begin

  ----------------------------------------------------------------------------
  -- Memorias: sequencia sorteada e resposta do jogador
  ----------------------------------------------------------------------------
  u_mem_seq : entity work.memoria_passos
    generic map (PROFUNDIDADE => MAX_NIVEL)
    port map (clk => clk, rst => rst, we => we_seq,
              addr_w => tamanho_seq, din => din_seq,
              addr_r => indice, dout => seq_dout);

  u_mem_resp : entity work.memoria_passos
    generic map (PROFUNDIDADE => MAX_NIVEL)
    port map (clk => clk, rst => rst, we => we_resp,
              addr_w => qtd_resposta, din => chave_acionada,
              addr_r => indice, dout => resp_dout);

  ----------------------------------------------------------------------------
  -- Sorteio: usa os 4 bits menos significativos do LFSR. Valores de 0 a 9
  -- viram o numero do LED; valores de 10 a 15 sao descartados (amostragem por
  -- rejeicao) e um novo valor e testado no ciclo seguinte.
  ----------------------------------------------------------------------------
  din_seq        <= unsigned(lfsr_q(3 downto 0));
  sorteio_valido <= '1' when unsigned(lfsr_q(3 downto 0)) <= 9 else '0';

  we_seq  <= '1' when (estado = S_SORTEIA and sorteio_valido = '1') else '0';
  we_resp <= '1' when (estado = S_RESPOSTA and acionamento = '1') else '0';

  ----------------------------------------------------------------------------
  -- Registrador de estado + caminho de dados
  ----------------------------------------------------------------------------
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        estado           <= S_IDLE;
        tamanho_seq      <= (others => '0');
        qtd_resposta     <= (others => '0');
        indice           <= (others => '0');
        recorde_r        <= (others => '0');
        segundos_r       <= (others => '0');
        resposta_correta <= '0';
        timer_exibicao   <= 0;
        timer_aux        <= 0;
        pisca            <= '0';
        passo_vit        <= 0;
      else
        case estado is

          ------------------------------------------------------------------
          when S_IDLE =>
            timer_exibicao <= 0;
            if pulso_key1 = '1' then
              estado <= S_SORTEIA;
            end if;

          ------------------------------------------------------------------
          when S_SORTEIA =>
            if sorteio_valido = '1' then
              -- o passo e gravado na posicao tamanho_seq (we_seq) e o nivel sobe
              tamanho_seq      <= tamanho_seq + 1;
              if tamanho_seq + 1 > recorde_r then
                recorde_r <= tamanho_seq + 1;
              end if;
              indice           <= (others => '0');
              timer_exibicao   <= 0;
              resposta_correta <= '0';
              estado           <= S_MOSTRA_ON;
            end if;

          ------------------------------------------------------------------
          when S_MOSTRA_ON =>
            if timer_exibicao = T_ON - 1 then
              timer_exibicao <= 0;
              estado         <= S_MOSTRA_OFF;
            else
              timer_exibicao <= timer_exibicao + 1;
            end if;

          ------------------------------------------------------------------
          when S_MOSTRA_OFF =>
            if timer_exibicao = T_OFF - 1 then
              timer_exibicao <= 0;
              if indice + 1 = tamanho_seq then
                -- ultimo passo mostrado: inicia a fase de resposta
                qtd_resposta <= (others => '0');
                segundos_r   <= resize(tamanho_seq * to_unsigned(SEG_POR_PASSO, 4), 7);
                estado       <= S_RESPOSTA;
              else
                indice <= indice + 1;
                estado <= S_MOSTRA_ON;
              end if;
            else
              timer_exibicao <= timer_exibicao + 1;
            end if;

          ------------------------------------------------------------------
          when S_RESPOSTA =>
            -- contagem regressiva: 1 pulso por segundo
            if tick_1s = '1' then
              segundos_r <= segundos_r - 1;
              if segundos_r = 1 then            -- chegou a zero: tempo esgotado
                timer_exibicao <= 0;
                timer_aux      <= 0;
                pisca          <= '1';
                estado         <= S_ERRO;
              end if;
            end if;
            -- cada acionamento valido e gravado (we_resp) e contado
            -- (esta decisao vem depois: se coincidir com o fim do tempo,
            --  o ultimo acionamento prevalece)
            if acionamento = '1' then
              qtd_resposta <= qtd_resposta + 1;
              if qtd_resposta + 1 = tamanho_seq then
                indice <= (others => '0');
                estado <= S_CONFERE;
              end if;
            end if;

          ------------------------------------------------------------------
          when S_CONFERE =>
            -- compara resposta x sequencia, uma posicao por ciclo
            if indice = tamanho_seq then
              resposta_correta <= '1';
              timer_exibicao   <= 0;
              estado           <= S_ACERTO;
            elsif seq_dout /= resp_dout then
              resposta_correta <= '0';
              timer_exibicao   <= 0;
              timer_aux        <= 0;
              pisca            <= '1';
              estado           <= S_ERRO;
            else
              indice <= indice + 1;
            end if;

          ------------------------------------------------------------------
          when S_ACERTO =>
            if tamanho_seq = MAX_NIVEL then
              timer_exibicao <= 0;
              timer_aux      <= 0;
              passo_vit      <= 0;
              estado         <= S_VITORIA;
            elsif timer_exibicao = T_ACERTO - 1 then
              timer_exibicao <= 0;
              estado         <= S_SORTEIA;     -- proximo nivel: +1 passo
            else
              timer_exibicao <= timer_exibicao + 1;
            end if;

          ------------------------------------------------------------------
          when S_ERRO =>
            if timer_aux = T_PISCA - 1 then
              timer_aux <= 0;
              pisca     <= not pisca;
            else
              timer_aux <= timer_aux + 1;
            end if;
            if timer_exibicao = T_ERRO - 1 then
              -- fim de jogo: reinicia (o recorde e mantido)
              timer_exibicao <= 0;
              tamanho_seq    <= (others => '0');
              qtd_resposta   <= (others => '0');
              indice         <= (others => '0');
              estado         <= S_IDLE;
            else
              timer_exibicao <= timer_exibicao + 1;
            end if;

          ------------------------------------------------------------------
          when S_VITORIA =>
            if timer_aux = T_PASSO_VIT - 1 then
              timer_aux <= 0;
              if passo_vit = 9 then
                passo_vit <= 0;
              else
                passo_vit <= passo_vit + 1;
              end if;
            else
              timer_aux <= timer_aux + 1;
            end if;
            if timer_exibicao = T_VITORIA - 1 then
              timer_exibicao <= 0;
              tamanho_seq    <= (others => '0');
              qtd_resposta   <= (others => '0');
              indice         <= (others => '0');
              estado         <= S_IDLE;
            else
              timer_exibicao <= timer_exibicao + 1;
            end if;

        end case;
      end if;
    end if;
  end process;

  ----------------------------------------------------------------------------
  -- Saidas combinacionais (dependem apenas do estado e dos registradores)
  ----------------------------------------------------------------------------
  process (estado, seq_dout, sw_estavel, pisca, passo_vit)
    variable led : std_logic_vector(9 downto 0);
  begin
    led := (others => '0');
    case estado is
      when S_MOSTRA_ON =>
        if to_integer(seq_dout) <= 9 then
          led(to_integer(seq_dout)) := '1';   -- LED do passo atual
        end if;
      when S_RESPOSTA =>
        led := sw_estavel;                    -- LED acompanha a chave levantada
      when S_ERRO =>
        led := (others => pisca);             -- todos piscam
      when S_VITORIA =>
        led(passo_vit) := '1';                -- animacao sequencial
      when others =>
        null;
    end case;
    ledr <= led;
  end process;

  zera_tick <= '1' when estado /= S_RESPOSTA else '0';

  mostra_tempo <= '1' when (estado = S_RESPOSTA or estado = S_CONFERE or
                            estado = S_ACERTO   or estado = S_ERRO) else '0';

  nivel              <= resize(tamanho_seq, 7);
  recorde            <= resize(recorde_r, 7);
  segundos_restantes <= segundos_r;

end architecture;
