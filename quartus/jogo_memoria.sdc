# Clock de 50 MHz da DE10-Lite
create_clock -name MAX10_CLK1_50 -period 20.000 [get_ports MAX10_CLK1_50]
derive_clock_uncertainty
# Chaves, botoes: entradas assincronas (ja sincronizadas no projeto)
set_false_path -from [get_ports {SW[*] KEY[*]}]
