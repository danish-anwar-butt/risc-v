onerror {resume}
radix define ALU_OP {
  4'b0000 "ADD",  4'b0001 "SLL",  4'b0010 "SLT",  4'b0011 "SLTU",
  4'b0100 "XOR",  4'b0101 "SRL",  4'b0110 "OR",   4'b0111 "AND",
  4'b1000 "SUB",  4'b1101 "SRA",
  -default binary
}
add wave -noupdate -radix ALU_OP      /alu_tb/op
add wave -noupdate -radix hexadecimal /alu_tb/opa
add wave -noupdate -radix hexadecimal /alu_tb/opb
add wave -noupdate -radix decimal /alu_tb/result
configure wave -timelineunits ns
update
