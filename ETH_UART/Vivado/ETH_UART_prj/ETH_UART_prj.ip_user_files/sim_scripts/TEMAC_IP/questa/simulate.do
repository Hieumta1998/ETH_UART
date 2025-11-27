onbreak {quit -f}
onerror {quit -f}

vsim -t 1ps -lib xil_defaultlib TEMAC_IP_opt

do {wave.do}

view wave
view structure
view signals

do {TEMAC_IP.udo}

run -all

quit -force
