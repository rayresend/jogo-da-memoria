# ============================================================================
# simula.do - ModelSim / Questa (Intel FPGA Edition)
# Uso (dentro da pasta sim/):   do simula.do
# Para outro testbench, troque a linha vsim por:
#   vsim -voptargs=+acc work.tb_entradas
#   vsim -voptargs=+acc work.tb_lfsr_sorteio
# ============================================================================
quit -sim
if {[file exists work]} {vdel -lib work -all}
vlib work
vmap work work

vcom -93 -work work ../src/sincronizador.vhd
vcom -93 -work work ../src/debounce.vhd
vcom -93 -work work ../src/detector_acionamento.vhd
vcom -93 -work work ../src/pulso_botao.vhd
vcom -93 -work work ../src/lfsr.vhd
vcom -93 -work work ../src/base_tempo.vhd
vcom -93 -work work ../src/memoria_passos.vhd
vcom -93 -work work ../src/decod_7seg.vhd
vcom -93 -work work ../src/display_2dig.vhd
vcom -93 -work work ../src/jogo_fsm.vhd
vcom -93 -work work ../src/jogo_memoria.vhd
vcom -93 -work work ../tb/tb_entradas.vhd
vcom -93 -work work ../tb/tb_lfsr_sorteio.vhd
vcom -93 -work work ../tb/tb_jogo_memoria.vhd

vsim -voptargs=+acc work.tb_jogo_memoria

add wave -divider {Entradas}
add wave -radix binary   /tb_jogo_memoria/KEY
add wave -radix binary   /tb_jogo_memoria/SW
add wave -divider {Eventos}
add wave -radix binary   /tb_jogo_memoria/dut/sw_estavel
add wave                 /tb_jogo_memoria/dut/acionamento
add wave -radix unsigned /tb_jogo_memoria/dut/chave_acionada
add wave                 /tb_jogo_memoria/dut/pulso_key1
add wave -divider {FSM}
add wave                 /tb_jogo_memoria/dut/u_fsm/estado
add wave -radix unsigned /tb_jogo_memoria/dut/u_fsm/tamanho_seq
add wave -radix unsigned /tb_jogo_memoria/dut/u_fsm/indice
add wave -radix unsigned /tb_jogo_memoria/dut/u_fsm/qtd_resposta
add wave -radix unsigned /tb_jogo_memoria/dut/u_fsm/segundos_r
add wave                 /tb_jogo_memoria/dut/tick_1s
add wave -radix hex      /tb_jogo_memoria/dut/lfsr_q
add wave -divider {Saidas}
add wave -radix binary   /tb_jogo_memoria/LEDR
add wave -radix hex      /tb_jogo_memoria/HEX5
add wave -radix hex      /tb_jogo_memoria/HEX4
add wave -radix hex      /tb_jogo_memoria/HEX3
add wave -radix hex      /tb_jogo_memoria/HEX2
add wave -radix hex      /tb_jogo_memoria/HEX1
add wave -radix hex      /tb_jogo_memoria/HEX0

run -all
wave zoom full
