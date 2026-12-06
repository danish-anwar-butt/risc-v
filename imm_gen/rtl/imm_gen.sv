module imm_gen
  import ctrl_pkg::*;
(
  input  logic [31:0] inst,
  input  imm_sel_e    imm_sel,   // from ctrl_rom: ctrl.imm_sel
  output logic [31:0] imm
);
  logic s;
  assign s = inst[31];

  always_comb begin
    unique case (imm_sel)
      IMM_I:   imm = {{20{s}}, inst[31:20]};
      IMM_S:   imm = {{20{s}}, inst[31:25], inst[11:7]};
      IMM_B:   imm = {{19{s}}, inst[31], inst[7], inst[30:25], inst[11:8], 1'b0};
      IMM_U:   imm = {inst[31:12], 12'b0};
      IMM_J:   imm = {{11{s}}, inst[31], inst[19:12], inst[20], inst[30:21], 1'b0};
      IMM_Z:   imm = {27'b0, inst[19:15]};
      default: imm = 32'b0;
    endcase
  end
endmodule