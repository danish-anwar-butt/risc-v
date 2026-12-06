module rf #(
  parameter int XLEN        = 32,
  parameter bit RESET_REGS  = 1'b1    // 1: reset clears x1..x31 (clean simulation)
)(
  input  logic            clk,
  input  logic            rst_n,      // synchronous, active-low

  // write port
  input  logic            we,
  input  logic [4:0]      waddr,      // rd
  input  logic [XLEN-1:0] wdata,

  // read ports
  input  logic [4:0]      raddr1,     // rs1
  input  logic [4:0]      raddr2,     // rs2
  output logic [XLEN-1:0] rdata1,
  output logic [XLEN-1:0] rdata2
);

  // x0 has no storage: it is wired to zero below
  logic [XLEN-1:0] regs [1:31];

  always_ff @(posedge clk) begin
    if (RESET_REGS && !rst_n) begin
      for (int i = 1; i < 32; i++) regs[i] <= '0;
    end else if (we && waddr != 5'd0) begin
      regs[waddr] <= wdata;
    end
  end

  // Asynchronous (combinational) reads. Reading x0 always gives 0.
  assign rdata1 = (raddr1 == 5'd0) ? '0 : regs[raddr1];
  assign rdata2 = (raddr2 == 5'd0) ? '0 : regs[raddr2];

endmodule