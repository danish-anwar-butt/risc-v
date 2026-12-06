module pc #(
  parameter logic [31:0] RESET_VECTOR = 32'h0000_0000
)(
  input  logic        clk,
  input  logic        rst_n,       // synchronous, active-low

  // from the decoder (ctrl word)
  input  logic        branch,
  input  logic        jump,        // JAL or JALR
  input  logic        jalr,        // 1: target = rs1 + imm, 0: target = pc + imm

  // from the datapath
  input  logic        br_cond,     // branch condition result (beq, bne, blt, ...)
  input  logic [31:0] imm,         // decoded immediate
  input  logic [31:0] rs1_data,    // register rs1 value (for JALR)

  output logic [31:0] pc,          // current instruction address
  output logic [31:0] pc_plus4     // link address for JAL/JALR write-back
);

  logic [31:0] pc_next;
  logic [31:0] target;
  logic        taken;

  assign pc_plus4 = pc + 32'd4;

  // JAL and branches: pc + imm.  JALR: (rs1 + imm) with bit 0 cleared.
  assign target = jalr ? ((rs1_data + imm) & ~32'd1)
                       : (pc + imm);

  // A jump always redirects; a branch only when its condition is true
  assign taken = jump | (branch & br_cond);

  assign pc_next = taken ? target : pc_plus4;

  always_ff @(posedge clk) begin
    if (!rst_n) pc <= RESET_VECTOR;
    else        pc <= pc_next;
  end

endmodule