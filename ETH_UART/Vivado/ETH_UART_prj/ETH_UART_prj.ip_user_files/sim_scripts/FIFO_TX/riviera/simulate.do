onbreak {quit -force}
onerror {quit -force}

asim -t 1ps +access +r +m+FIFO_TX -L xpm -L fifo_generator_v13_2_5 -L xil_defaultlib -L unisims_ver -L unimacro_ver -L secureip -O5 xil_defaultlib.FIFO_TX xil_defaultlib.glbl

do {wave.do}

view wave
view structure

do {FIFO_TX.udo}

run -all

endsim

quit -force
