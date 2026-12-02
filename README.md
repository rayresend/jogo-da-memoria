# Jogo da Memória em VHDL — FPGA Terasic DE10-Lite

Implementação completa em **VHDL** de um jogo eletrônico de memorização de sequências (estilo *Genius*) para a placa **Terasic DE10-Lite** (FPGA **Intel MAX 10 — 10M50DAF484C7G**), desenvolvido como projeto final da disciplina de **Laboratório de Lógica e Sistemas Digitais** da **Universidade Federal de Itajubá (UNIFEI — Campus Pouso Alegre)**.

O sistema opera de forma totalmente síncrona a **50 MHz**, controlado por uma **Máquina de Estados Finitos (FSM)** de 9 estados sem dependência de microcontroladores ou processadores embarcados.

---

## Autoras e Orientação

- **Maria Clara Jardim de Andrade** — Engenharia de Software (UNIFEI)
- **Rayssa Gomes Resende** — Engenharia de Software (UNIFEI)
- **Orientador:** Prof. Rafael Sanchotene Silva

---

## Visão Geral do Funcionamento

1. **Início da Partida:** Com o sistema em repouso (`S_IDLE`), o jogador pressiona `KEY[1]` para iniciar.
2. **Sorteio e Exibição:** A cada nível (de `01` até `25`), um novo passo de `0` a `9` é sorteado por um gerador pseudoaleatório **LFSR de 16 bits** (com amostragem por rejeição) e adicionado à sequência armazenada. Os LEDs `LEDR[9:0]` exibem a sequência acumulada (`0,5 s` acesos, `0,25 s` apagados entre passos).
3. **Resposta Cronometrada:** Na fase de resposta (`S_RESPOSTA`), o jogador tem **3 segundos por passo** (até `75 s` no nível 25) para reproduzir a sequência subindo e abaixando as chaves deslizantes correspondentes (`SW[9:0]`). Enquanto uma chave está levantada, o LED correspondente (`LEDR[i]`) acende como retorno visual.
4. **Conferência e Pontuação:**
   - **Acerto:** Pausa de confirmação de `1,0 s` (`S_ACERTO`), avanço para o próximo nível e atualização automática do recorde da sessão.
   - **Erro ou Tempo Esgotado:** Todos os 10 LEDs piscam por `3,0 s` (`S_ERRO`), o nível volta a `00` e o recorde da sessão é preservado.
   - **Vitória (`25` passos):** Animação luminosa sequencial nos LEDs por `5,0 s` (`S_VITORIA`) antes de retornar ao início.
   - **Reset Global:** Pressionar `KEY[0]` a qualquer momento reinicia imediatamente a FSM, zera as memórias, o nível e o recorde.

---

## Interface Física (DE10-Lite)

| Sinal | Direção / Largura | Função na Placa |
| :--- | :--- | :--- |
| `MAX10_CLK1_50` | Entrada (`1 bit`) | Clock principal do sistema (`50 MHz`, período de `20 ns`). |
| `KEY[0]` | Entrada (`1 bit`) | Reset global (ativo em nível baixo `'0'`). Sincronizado internamente; zera jogo e recorde. |
| `KEY[1]` | Entrada (`1 bit`) | Botão de início de partida (ativo em nível baixo `'0'`, com *debounce* de `10 ms`). |
| `SW[9:0]` | Entrada (`10 bits`) | Chaves do jogador (ativas em `'1'`). Subir e abaixar registra o passo `0` a `9`. |
| `LEDR[9:0]` | Saída (`10 bits`) | Exibem a sequência sorteada, espelham `SW` na resposta, piscam no erro e animam na vitória. |
| `HEX5` e `HEX4` | Saída (`2 × 8 bits`) | Displays de 7 segmentos (ativos em `'0'`) indicando o **nível atual** (`00` a `25`). |
| `HEX3` e `HEX2` | Saída (`2 × 8 bits`) | Displays de 7 segmentos (ativos em `'0'`) indicando o **recorde da sessão** (`00` a `25`). |
| `HEX1` e `HEX0` | Saída (`2 × 8 bits`) | Displays de 7 segmentos (ativos em `'0'`) para a **contagem regressiva** (apagados fora da resposta). |

---

## Estrutura do Repositório

```text
jogo-memoria-vhdl/
├── src/                           # Código VHDL sintetizável (11 módulos)
│   ├── jogo_memoria.vhd           # Entidade de topo (top-level) e interconexão com a DE10-Lite
│   ├── jogo_fsm.vhd               # Unidade de controle (FSM de 9 estados) e datapath principal
│   ├── sincronizador.vhd          # Sincronizador de 2 flip-flops contra metaestabilidade
│   ├── debounce.vhd               # Filtro anti-trepidação de 10 ms (500.000 ciclos @ 50 MHz)
│   ├── detector_acionamento.vhd   # Detector de borda de descida ('1' -> '0') com codificador de prioridade
│   ├── pulso_botao.vhd            # Condicionamento e detector de pulso único para KEY[1]
│   ├── lfsr.vhd                   # Gerador pseudoaleatório LFSR de 16 bits (x^16 + x^14 + x^13 + x^11 + 1)
│   ├── base_tempo.vhd             # Divisor de clock parametrizável para geração de tick de 1 segundo
│   ├── memoria_passos.vhd         # Banco de registradores 25x4 bits (sequência sorteada e resposta)
│   ├── display_2dig.vhd           # Conversor binário (00..99) para dezenas e unidades em 7 segmentos
│   └── decod_7seg.vhd             # Decodificador BCD para display de 7 segmentos (ativo em baixo)
├── tb/                            # Testbenches autoverificáveis (VHDL-2008)
│   ├── tb_jogo_memoria.vhd        # Simulação integrada caixa-preta (reset, erro, timeout, ruído e vitória)
│   ├── tb_entradas.vhd            # Teste unitário de sincronização, debounce e borda de descida
│   └── tb_lfsr_sorteio.vhd        # Validação do período máximo (65.535) e amostragem por rejeição
├── sim/                           # Scripts de simulação
│   └── simula.do                  # Script automatizado para compilação e execução no ModelSim
├── quartus/                       # Arquivos de projeto e restrições físicas
│   ├── pinos_DE10-Lite.qsf        # Atribuição completa de pinos da Terasic DE10-Lite
│   └── jogo_memoria.sdc           # Restrições temporais (Timing Constraints) para 50 MHz
└── docs/                          # Documentação técnica
    └── Relatorio_Final_Jogo_da_Memoria_VHDL_v3.docx
```

---

## Arquitetura da Máquina de Estados (`jogo_fsm`)

A unidade de controle é composta por **9 estados** mutuamente exclusivos:

- `S_IDLE`: Estado inicial de repouso; aguarda pulso em `KEY[1]`.
- `S_SORTEIA`: Lê os 4 bits menos significativos do LFSR e aplica amostragem por rejeição (`0` a `9`) para gravar o novo passo sem viés estatístico.
- `S_MOSTRA_ON`: Acende o LED correspondente ao passo `sequencia[indice]` por `0,5 s`.
- `S_MOSTRA_OFF`: Mantém os LEDs apagados por `0,25 s` entre passos consecutivos; ao fim da sequência, carrega `segundos_r = 3 × tamanho_seq`.
- `S_RESPOSTA`: Captura os acionamentos das chaves `SW[9:0]` enquanto decrementa o cronômetro a cada `1 s`.
- `S_CONFERE`: Compara posição a posição (`1` ciclo por passo) a memória de resposta com a memória da sequência.
- `S_ACERTO`: Pausa de `1,0 s` confirmando o acerto da rodada; avança para `S_VITORIA` se atingir `MAX_NIVEL = 25` ou retorna a `S_SORTEIA`.
- `S_ERRO`: Pisca todos os LEDs a cada `125 ms` durante `3,0 s`, zera o nível atual e retorna a `S_IDLE` mantendo o recorde.
- `S_VITORIA`: Executa animação sequencial nos LEDs a cada `100 ms` durante `5,0 s` e retorna a `S_IDLE`.

---

## Como Simular (ModelSim)

Os testbenches utilizam os *generics* `CLK_HZ = 1000`, `DEB_CICLOS = 4` e `MAX_NIVEL = 3` para acelerar a verificação temporal e requerem o padrão **IEEE Std 1076-2008 (`-2008`)**.

1. Abra o **ModelSim - Intel FPGA Edition** e navegue até a raiz do repositório:
   ```tcl
   cd /caminho/para/jogo-memoria-vhdl
   ```
2. Execute o script de simulação:
   ```tcl
   do sim/simula.do
   ```
3. Ou compile manualmente via terminal/console:
   ```bash
   vlib work
   vcom -2008 src/*.vhd tb/*.vhd
   vsim -c work.tb_jogo_memoria -do "run -all; quit"
   ```

---

## Como Sintetizar e Gravar na FPGA (Intel Quartus Prime)

1. Abra o **Intel Quartus Prime Lite Edition** (testado na versão `20.1.0`) e crie ou abra o projeto apontando para o dispositivo **`10M50DAF484C7G`**.
2. Adicione todos os arquivos `.vhd` da pasta `src/` e defina **`jogo_memoria`** como *Top-Level Entity*.
3. Importe a atribuição de pinos e restrições temporais:
   - **Assignments > Import Assignments...** → selecione `quartus/pinos_DE10-Lite.qsf`.
   - Adicione `quartus/jogo_memoria.sdc` em **Assignments > Settings > TimeQuest Timing Analyzer**.
4. Execute **Processing > Start Compilation**.
5. Conecte a placa **Terasic DE10-Lite** via cabo USB-Blaster, abra **Tools > Programmer**, selecione o arquivo `output_files/jogo_memoria.sof` e clique em **Start**.

---

## Resultados de Síntese (Intel MAX 10 — `10M50DAF484C7G`)

| Métrica | Resultado |
| :--- | :--- |
| **Elementos Lógicos (LEs/LUTs)** | `1.074 / 49.760` (`2%`) |
| **Registradores Dedicados** | `599` |
| **Pinos Utilizados** | `71 / 360` (`20%`) |
| **Frequência Máxima ($F_{\max}$)** | `80,58 MHz` (margem de `61%` acima do clock de `50 MHz`) |
````[cite: 5.1]
