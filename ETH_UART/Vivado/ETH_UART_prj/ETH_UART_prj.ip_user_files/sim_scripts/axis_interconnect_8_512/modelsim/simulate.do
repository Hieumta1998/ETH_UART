onbreak {quit -f}
onerror {quit -f}

vsim -voptargs="+acc" -t 1ps -L xpm -L fifo_generator_v13_2_5 -L axis_interconnect_v1_1_18 -L xil_defaultlib -L unisims_ver -L unimacro_ver -L secureip -lib xil_defaultlib xil_defaultlib.axis_interconnect_8_512 xil_defaultlib.glbl

do {wave.do}

view wave
view structure
view signals

do {axis_interconnect_8_512.udo}

run -all

quit -force
