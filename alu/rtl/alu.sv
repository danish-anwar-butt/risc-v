`timescale 1ns/1ps
// RV32I ALU
module alu
  import alu_pkg::*;
#(
  parameter int XLEN = 32
)(
  input  logic [XLEN-1:0] a,
  input  logic [XLEN-1:0] b,
  input  logic [3:0]      op,       // alu_pkg::alu_op_e encoding
  output logic [XLEN-1:0] result,
  output logic            zero      // result == 0 (used by BEQ/BNE)
);
  
  // ceil log2 for calculating length
  localparam int SHW = $clog2(XLEN);
  logic [SHW-1:0] shamt;
  
  assign shamt = b[SHW-1:0];

  always_comb begin
    case (op)
      ALU_ADD : result = a + b;
      ALU_SUB : result = a - b;
      ALU_SLL : result = a << shamt; // shift left logical
      ALU_SLT : result = {{(XLEN-1){1'b0}}, ($signed(a) < $signed(b))}; // less than signed
      ALU_SLTU: result = {{(XLEN-1){1'b0}}, (a < b)};   // less than unsigned
      ALU_XOR : result = a ^ b; 
      ALU_SRL : result = a >> shamt;
      ALU_SRA : result = $signed(a) >>> shamt; // shift right arithematic
      ALU_OR  : result = a | b;
      ALU_AND : result = a & b;
      default : result = '0;
    endcase
  end

  assign zero = (result == '0);
endmodule