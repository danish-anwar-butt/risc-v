`timescale 1ns/1ps
module imm_gen_tb;

  import ctrl_pkg::*;

  logic [31:0] inst    = 32'd0;
  imm_sel_e    imm_sel = IMM_I;   // from ctrl_rom: ctrl.imm_sel
  wire  [31:0] imm;

  int errors = 0;

  imm_gen DUT ( .inst, .imm_sel, .imm  );

  initial begin
    $timeformat(-9, 2, " ns:", 10);
    $monitor("At %t  inst=%h imm_sel=%0d imm=%h",
             $time, inst, imm_sel, imm);
  end

  // Apply one instruction, wait for the logic to settle, compare
  task automatic check(input imm_sel_e sel, input logic [31:0] i,
                       input logic [31:0] exp, input string name);
    imm_sel = sel;
    inst    = i;
    #5;
    if (imm !== exp) begin
      errors++;
      $error("[%s] inst=%h got=%h exp=%h", name, i, imm, exp);
    end else
      $display("ok   [%s]", name);
  endtask

  initial begin
    #5;

    // Real instructions, assembled by hand from the spec
    check(IMM_I, 32'hFFF08093, 32'hFFFF_FFFF, "addi x1,x1,-1");
    check(IMM_S, 32'hFE20AE23, 32'hFFFF_FFFC, "sw x2,-4(x1)");
    check(IMM_B, 32'h00208463, 32'h0000_0008, "beq x1,x2,+8");
    check(IMM_U, 32'h123452B7, 32'h1234_5000, "lui x5,0x12345");
    check(IMM_Z, 32'h000F8073, 32'h0000_001F, "csr zimm=31, zero-extended");

    // Unused select encodings must give 0
    check(imm_sel_e'(3'd6), 32'hFFFF_FFFF, 32'h0, "sel=6");
    check(imm_sel_e'(3'd7), 32'hFFFF_FFFF, 32'h0, "sel=7");

    if (errors == 0) $display("PASS");
    else             $display("FAIL: %0d error(s)", errors);
    $finish;
  end

endmodule