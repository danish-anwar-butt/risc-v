`timescale 1ns/1ps
// ALU operation encoding = {funct7[5], funct3} straight from the RV32I instruction,
// so the decoder can drive the ALU without a translation table.
package alu_pkg;
  typedef enum logic [3:0] {
    ALU_ADD  = 4'b0000,   // funct7[5]=0, funct3=000
    ALU_SLL  = 4'b0001,   //              funct3=001
    ALU_SLT  = 4'b0010,   //              funct3=010
    ALU_SLTU = 4'b0011,   //              funct3=011
    ALU_XOR  = 4'b0100,   //              funct3=100
    ALU_SRL  = 4'b0101,   // funct7[5]=0, funct3=101
    ALU_OR   = 4'b0110,   //              funct3=110
    ALU_AND  = 4'b0111,   //              funct3=111
    ALU_SUB  = 4'b1000,   // funct7[5]=1, funct3=000
    ALU_SRA  = 4'b1101    // funct7[5]=1, funct3=101
  } alu_op_e;
endpackage
