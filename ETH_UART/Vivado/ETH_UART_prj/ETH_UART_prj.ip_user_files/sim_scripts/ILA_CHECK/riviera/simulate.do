onbreak {quit -force}
onerror {quit -force}

asim -t 1ps +access +r +m+ILA_CHECK -L xpm -L xil_defaultlib -L unisims_ver -L unimacro_ver -L secureip -O5 xil_defaultlib.ILA_CHECK xil_defaultlib.glbl

do {wave.do}

view wave
view structure

do {ILA_CHECK.udo}

run -all

endsim

quit -force
