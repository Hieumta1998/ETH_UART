onbreak {quit -f}
onerror {quit -f}

vsim -t 1ps -lib xil_defaultlib ila_uart_internal_opt

do {wave.do}

view wave
view structure
view signals

do {ila_uart_internal.udo}

run -all

quit -force
