`timescale 1ns/1ps
module ctrl_rom_tb;
  import ctrl_pkg::*;

  logic [4:0] opcode5 = '0;
  ctrl_t      ctrl;

  int errors = 0;
  int checks = 0;

  ctrl_rom DUT (.opcode5(opcode5), .ctrl(ctrl));

  // ------------------------------------------------------------
  // Expected control word, written from the RISC-V opcode table.
  // Separate from the DUT so a mistake isn't copied into both.
  // ------------------------------------------------------------
  function automatic ctrl_t expected(input logic [4:0] op);
    ctrl_t e = '0;
    case (op)
      5'b01100: begin e.valid=1; e.reg_write=1; e.alu_op=ALUOP_FUNC; end            // OP
      5'b00100: begin e.valid=1; e.reg_write=1; e.alu_b_imm=1;
                      e.imm_sel=IMM_I; e.alu_op=ALUOP_FUNC; end                     // OP-IMM
      5'b00000: begin e.valid=1; e.reg_write=1; e.alu_b_imm=1; e.mem_read=1;
                      e.wb_sel=WB_MEM; e.imm_sel=IMM_I; end                         // LOAD
      5'b01000: begin e.valid=1; e.alu_b_imm=1; e.mem_write=1; e.imm_sel=IMM_S; end // STORE
      5'b11000: begin e.valid=1; e.branch=1; e.imm_sel=IMM_B; e.alu_op=ALUOP_BR; end// BRANCH
      5'b11011: begin e.valid=1; e.reg_write=1; e.jump=1;
                      e.wb_sel=WB_PC4; e.imm_sel=IMM_J; end                         // JAL
      5'b11001: begin e.valid=1; e.reg_write=1; e.jump=1; e.jalr=1; e.alu_b_imm=1;
                      e.wb_sel=WB_PC4; e.imm_sel=IMM_I; end                         // JALR
      5'b01101: begin e.valid=1; e.reg_write=1; e.alu_b_imm=1;
                      e.a_sel=A_ZERO; e.imm_sel=IMM_U; end                          // LUI
      5'b00101: begin e.valid=1; e.reg_write=1; e.alu_b_imm=1;
                      e.a_sel=A_PC; e.imm_sel=IMM_U; end                            // AUIPC
      default: ;                                                                    // illegal
    endcase
    return e;
  endfunction

  task automatic fail(input string msg);
    errors++;
    if (errors <= 20) $error("%s", msg);     // cap the log
  endtask

  // Print one line per field that differs, so the log shows what is wrong
  `define CMP(F) if (ctrl.F !== e.F) \
      fail($sformatf("opcode5=%05b field %-9s got=%0d exp=%0d", op, `"F`", ctrl.F, e.F));

  // Apply one opcode and check everything about the result
  task automatic check(input logic [4:0] op);
    ctrl_t e;
    e = expected(op);
    opcode5 = op;
    #1;
    checks++;

    // 1) Exact match against the table, field by field
    `CMP(valid)     `CMP(reg_write) `CMP(alu_b_imm) `CMP(a_sel)
    `CMP(mem_read)  `CMP(mem_write) `CMP(wb_sel)    `CMP(branch)
    `CMP(jump)      `CMP(jalr)      `CMP(imm_sel)   `CMP(alu_op)

    // 2) No X or Z anywhere
    if ($isunknown(ctrl))
      fail($sformatf("opcode5=%05b output has X/Z: %b", op, ctrl));

    // 3) Rules that must hold for every row, whatever the table says
    if (!ctrl.valid && ctrl !== '0)
      fail($sformatf("opcode5=%05b illegal row has non-zero control", op));
    if (ctrl.mem_read && ctrl.mem_write)
      fail($sformatf("opcode5=%05b reads and writes memory", op));
    if (ctrl.branch && ctrl.jump)
      fail($sformatf("opcode5=%05b is branch and jump", op));
    if (ctrl.jalr && !ctrl.jump)
      fail($sformatf("opcode5=%05b jalr without jump", op));
    if (ctrl.mem_read && !(ctrl.reg_write && ctrl.wb_sel == WB_MEM))
      fail($sformatf("opcode5=%05b load must write back memory data", op));
    if (ctrl.mem_write && ctrl.reg_write)
      fail($sformatf("opcode5=%05b store must not write a register", op));
    if (ctrl.branch && ctrl.reg_write)
      fail($sformatf("opcode5=%05b branch must not write a register", op));
    if (ctrl.jump && !(ctrl.reg_write && ctrl.wb_sel == WB_PC4))
      fail($sformatf("opcode5=%05b jump must write back PC+4", op));
  endtask

  // ------------------------------------------------------------
  // Stimulus
  // ------------------------------------------------------------
  int legal_count;

  initial begin
    $display("ctrl_rom_tb: start");

    // Exhaustive: all 32 inputs, counting up
    for (int i = 0; i < 32; i++) check(i[4:0]);

    // Same inputs counting down. A latch or any state would keep the
    // previous row's value and only show up when the order changes.
    for (int i = 31; i >= 0; i--) check(i[4:0]);

    // Sanity: the table must define exactly 9 legal opcodes
    legal_count = 0;
    for (int i = 0; i < 32; i++) if (expected(i[4:0]).valid) legal_count++;
    checks++;
    if (legal_count != 9)
      fail($sformatf("expected table has %0d legal opcodes, want 9", legal_count));

    $display("ctrl_rom_tb: %0d checks, %0d errors", checks, errors);
    if (errors == 0 && checks > 0) $display("TEST PASSED");
    else                           $display("TEST FAILED");
    $finish;
  end

endmodule