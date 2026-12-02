# Jogo da Memória (estilo Genius) em VHDL — DE10-Lite

Laboratório de Sistemas Digitais — Prof. Rafael Sanchotene
Integrantes: Maria Clara Jardim de Andrade e Rayssa Gomes Resende

## Estrutura

```
src/        código-fonte VHDL (topo: jogo_memoria.vhd)
tb/         testbenches (tb_entradas, tb_lfsr_sorteio, tb_jogo_memoria)
sim/        simula.do  (script do ModelSim / Questa)
quartus/    pinos_DE10-Lite.qsf (pinagem) e jogo_memoria.sdc (clock)
```

## Módulos

| Arquivo | Função |
|---|---|
| `jogo_memoria.vhd` | topo: liga tudo às portas da placa |
| `sincronizador.vhd` | 2 flip-flops contra metaestabilidade (chaves e KEY1) |
| `debounce.vhd` | anti-trepidação (10 ms estável) |
| `detector_acionamento.vhd` | 1 pulso por movimento de chave (subir e abaixar) + nº da chave |
| `pulso_botao.vhd` | pulso de 1 ciclo ao pressionar o KEY1 |
| `lfsr.vhd` | gerador pseudoaleatório de 16 bits (período 65535) |
| `base_tempo.vhd` | pulso de 1 s (contagem regressiva) |
| `memoria_passos.vhd` | banco 25×4 bits (usado para sequência e para resposta) |
| `jogo_fsm.vhd` | FSM (9 estados) + contadores e controle |
| `decod_7seg.vhd`, `display_2dig.vhd` | displays de 7 segmentos |

## Como simular (ModelSim / Questa)

1. Abra o ModelSim, vá até a pasta `sim/` (`cd` no console).
2. `do simula.do` — compila tudo e roda o `tb_jogo_memoria`.
3. Os testes imprimem `OK:` ou `FALHA:` no console e um resumo no final.
4. Para os outros testbenches, troque a linha `vsim` do script
   (`work.tb_entradas` ou `work.tb_lfsr_sorteio`).

## Como compilar no Quartus

1. Novo projeto, dispositivo **10M50DAF484C7G**, entidade de topo **jogo_memoria**.
2. Adicione todos os arquivos de `src/`.
3. `Assignments > Import Assignments` com `quartus/pinos_DE10-Lite.qsf`
   (confira os pinos com o manual da placa) e adicione `quartus/jogo_memoria.sdc`.
4. Compile e grave pelo Programmer (USB-Blaster).

## Desenvolvimento incremental (sugestão do professor)

O número de passos para vencer é o parâmetro `MAX_NIVEL` do topo
(`jogo_memoria.vhd`, valor padrão 25). Sugestão: 3 → 8 → 25.
Altere apenas o valor padrão do generic e recompile.

## Parâmetros de simulação

O testbench usa `CLK_HZ = 1000` (1 "segundo" = 1000 ciclos), `DEB_CICLOS = 4`
e `MAX_NIVEL = 3`, para a simulação terminar rápido. Na placa os valores
padrão (50 MHz, 10 ms, 25 níveis) já estão configurados.

## Regras do jogo (resumo)

- KEY0 = reset (a qualquer momento; zera também o recorde).
- KEY1 = inicia a partida (ignorado durante o jogo).
- Mantenha as chaves abaixadas antes de começar a responder.
- Cada passo = subir e abaixar a chave do LED mostrado.
- A resposta é conferida automaticamente ao completar o número de passos do nível.
- Tempo: 3 s por passo (nível 5 = 15 s). Erro ou tempo esgotado = fim de jogo.
