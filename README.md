# 🎮 Jogo da Memória (estilo Genius) em VHDL — FPGA DE10-Lite

Implementação completa em hardware digital de um **Jogo da Memória (estilo Genius)** de até **25 níveis**, desenvolvido em **VHDL modular e sintetizável** para a placa **Terasic DE10-Lite** (FPGA Intel MAX 10 — `10M50DAF484C7G`), sem o uso de microcontroladores ou processadores embarcados.

Projeto desenvolvido como trabalho final da disciplina de **Laboratório de Lógica e Sistemas Digitais** do curso de **Engenharia de Software** da **Universidade Federal de Itajubá (UNIFEI — Campus Pouso Alegre)**.

---

## 📋 Visão Geral e Funcionamento

O sistema opera de forma totalmente síncrona a partir do clock interno de **50 MHz** (`MAX10_CLK1_50`) e é coordenado por uma **Máquina de Estados Finitos (FSM) de 9 estados**:

1. **Início:** Pressionar `KEY1` inicia uma nova partida a partir do estado de repouso (`S_IDLE`).
2. **Sorteio Imparcial:** Um gerador pseudoaleatório **LFSR de 16 bits** com **amostragem por rejeição** sorteia um índice válido entre `0` e `9` (descartando valores de `10` a `15` para eliminar viés estatístico) e grava na memória de sequência.
3. **Exibição:** Os LEDs `LEDR[9:0]` exibem a sequência acumulada passo a passo (`0,5 s` aceso e `0,25 s` de intervalo).
4. **Resposta e Cronômetro:** O jogador reproduz a sequência subindo e abaixando as chaves deslizantes `SW[9:0]`. O tempo limite é de **3 segundos por passo** (até `75 s` no nível 25), exibido em contagem regressiva nos displays `HEX1–HEX0`.
5. **Conferência e Progressão:** Se a sequência estiver correta, o nível atual (`HEX5–HEX4`) e o recorde da sessão (`HEX3–HEX2`) são atualizados e o jogo avança até o nível 25 (`S_VITORIA`). Em caso de erro ou tempo esgotado (`S_ERRO`), todos os LEDs piscam por 3 segundos e o jogo retorna ao início preservando o recorde. O botão `KEY0` atua como reset global síncrono.

---

## 🏗️ Arquitetura e Estrutura do Repositório

O projeto foi dividido em **11 módulos sintetizáveis** parametrizados via `generics` (`CLK_HZ`, `DEB_CICLOS` e `MAX_NIVEL`), permitindo tanto a gravação na FPGA real quanto a simulação acelerada no ModelSim:

```text
├── src/                         # Códigos VHDL sintetizáveis
│   ├── jogo_memoria.vhd         # Módulo de topo (interliga subsistemas às portas físicas)
│   ├── jogo_fsm.vhd             # Unidade de controle (FSM de 9 estados e datapath)
│   ├── sincronizador.vhd        # Sincronizador de 2 flip-flops contra metaestabilidade
│   ├── debounce.vhd             # Filtro anti-trepidação mecânica (10 ms a 50 MHz)
│   ├── detector_acionamento.vhd # Detector de borda de descida com codificador de prioridade para SW[9:0]
│   ├── pulso_botao.vhd          # Gerador de pulso de 1 ciclo de clock para KEY1
│   ├── lfsr.vhd                 # Gerador pseudoaleatório LFSR de 16 bits (polinômio x^16+x^14+x^13+x^11+1)
│   ├── base_tempo.vhd           # Divisor de frequência para tick de 1 segundo (sincronizável via zera_tick)
│   ├── memoria_passos.vhd       # Banco de registradores 25×4 bits (escrita síncrona, leitura combinacional)
│   ├── display_2dig.vhd         # Conversor binário (0–99) para dezenas e unidades
│   └── decod_7seg.vhd           # Decodificador BCD para displays de 7 segmentos (ativo em nível baixo)
├── tb/                          # Testbenches autoverificáveis (VHDL)
│   ├── tb_jogo_memoria.vhd      # Testbench de sistema (caixa-preta simulando partidas completas e exceções)
│   ├── tb_entradas.vhd          # Teste unitário de sincronização, debounce e detecção de borda
│   └── tb_lfsr_sorteio.vhd      # Validação do período de 65.535 estados e taxa de rejeição
├── sim/                         # Scripts de automação de simulação
│   └── simula.do                # Script TCL para compilação e execução no ModelSim
└── quartus/                     # Arquivos de restrição e pinagem da DE10-Lite
    ├── pinos_DE10-Lite.qsf      # Mapeamento de pinos (SW, KEY, LEDR, HEX0–HEX5, CLK)
    └── jogo_memoria.sdc         # Restrições temporais (Timing Analyzer — clock de 20 ns)
