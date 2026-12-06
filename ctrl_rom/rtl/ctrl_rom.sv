module ctrl_rom
  import ctrl_pkg::*;
(
  input  logic [4:0] opcode5,   // inst[6:2]
  output ctrl_t      ctrl
);

  always_comb begin
    ctrl = '0;                  // default row: illegal / no side effects

    unique case (opcode5)

      5'b01100: begin           // OP (R-type): add, sub, and, or, ...
        ctrl.valid     = 1'b1;
        ctrl.reg_write = 1'b1;
        ctrl.alu_op    = ALUOP_FUNC;
      end

      5'b00100: begin           // OP-IMM: addi, andi, slli, ...
        ctrl.valid     = 1'b1;
        ctrl.reg_write = 1'b1;
        ctrl.alu_b_imm = 1'b1;
        ctrl.imm_sel   = IMM_I;
        ctrl.alu_op    = ALUOP_FUNC;
      end

      5'b00000: begin           // LOAD
        ctrl.valid     = 1'b1;
        ctrl.reg_write = 1'b1;
        ctrl.alu_b_imm = 1'b1;
        ctrl.mem_read  = 1'b1;
        ctrl.wb_sel    = WB_MEM;
        ctrl.imm_sel   = IMM_I;
      end

      5'b01000: begin           // STORE
        ctrl.valid     = 1'b1;
        ctrl.alu_b_imm = 1'b1;
        ctrl.mem_write = 1'b1;
        ctrl.imm_sel   = IMM_S;
      end

      5'b11000: begin           // BRANCH
        ctrl.valid     = 1'b1;
        ctrl.branch    = 1'b1;
        ctrl.imm_sel   = IMM_B;
        ctrl.alu_op    = ALUOP_BR;
      end

      5'b11011: begin           // JAL
        ctrl.valid     = 1'b1;
        ctrl.reg_write = 1'b1;
        ctrl.jump      = 1'b1;
        ctrl.wb_sel    = WB_PC4;
        ctrl.imm_sel   = IMM_J;
      end

      5'b11001: begin           // JALR
        ctrl.valid     = 1'b1;
        ctrl.reg_write = 1'b1;
        ctrl.jump      = 1'b1;
        ctrl.jalr      = 1'b1;
        ctrl.alu_b_imm = 1'b1;
        ctrl.wb_sel    = WB_PC4;
        ctrl.imm_sel   = IMM_I;
      end

      5'b01101: begin           // LUI
        ctrl.valid     = 1'b1;
        ctrl.reg_write = 1'b1;
        ctrl.alu_b_imm = 1'b1;
        ctrl.a_sel     = A_ZERO;
        ctrl.imm_sel   = IMM_U;
      end

      5'b00101: begin           // AUIPC
        ctrl.valid     = 1'b1;
        ctrl.reg_write = 1'b1;
        ctrl.alu_b_imm = 1'b1;
        ctrl.a_sel     = A_PC;
        ctrl.imm_sel   = IMM_U;
      end

      default: ;                // anything else stays illegal (all zero)

    endcase
  end

endmodule