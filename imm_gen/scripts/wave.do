onerror {resume}

add wave -noupdate -radix hexadecimal /imm_gen_tb/inst
add wave -noupdate -radix hexadecimal /imm_gen_tb/imm_sel
add wave -noupdate -radix decimal /imm_gen_tb/imm
configure wave -timelineunits ns
update
