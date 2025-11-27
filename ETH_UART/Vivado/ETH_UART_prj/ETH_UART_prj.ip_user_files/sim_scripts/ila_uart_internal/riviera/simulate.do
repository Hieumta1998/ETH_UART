onbreak {quit -force}
onerror {quit -force}

asim -t 1ps +access +r +m+ila_uart_internal -L xpm -L unisims_ver -L unimacro_ver -L secureip -O5 xil_defaultlib.ila_uart_internal xil_defaultlib.glbl

do {wave.do}

view wave
view structure

do {ila_uart_internal.udo}

run -all

endsim

quit -force
