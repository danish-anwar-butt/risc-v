module data_mem #(
  parameter int    DEPTH_WORDS = 1024,
  parameter string INIT_FILE   = ""
)(
  input  logic        clk,
  input  logic        we,
  input  logic [3:0]  be,                     // byte enables: be[0] = bits 7:0, ...
  input  logic [31:0] addr,                   // byte address
  input  logic [31:0] wdata,                  // already aligned to the byte lanes
  output logic [31:0] rdata                   // whole word at addr
);
  localparam int AW = $clog2(DEPTH_WORDS);

  logic [31:0] mem [DEPTH_WORDS];
  logic [AW-1:0] idx;
  assign idx = addr[AW+1:2];

  // Simulation-time contents. Because this block writes 'mem', the clocked
  // write below must be a plain 'always', not 'always_ff'.
  initial begin
    for (int i = 0; i < DEPTH_WORDS; i++) mem[i] = 32'd0;
    if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
  end

  always @(posedge clk) begin
    if (we)
      for (int b = 0; b < 4; b++)
        if (be[b]) mem[idx][8*b +: 8] <= wdata[8*b +: 8];
  end

  assign rdata = mem[idx];                    // old value during a write cycle
endmodule