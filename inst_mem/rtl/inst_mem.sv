module inst_mem #(
  parameter int    DEPTH_WORDS = 1024,        // 4 KiB
  parameter string INIT_FILE   = ""           // hex file, one 32-bit word per line
)(
  input  logic [31:0] addr,                   // byte address from the PC
  output logic [31:0] rdata
);
  localparam int AW = $clog2(DEPTH_WORDS);

  logic [31:0] mem [DEPTH_WORDS];

  initial begin
    // Unloaded words become NOPs (addi x0,x0,0), so a runaway PC never fetches X
    for (int i = 0; i < DEPTH_WORDS; i++) mem[i] = 32'h0000_0013;
    if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
  end

  // Word index = addr[AW+1:2]; the 2 low bits are the byte offset (always 0 for fetch)
  assign rdata = mem[addr[AW+1:2]];
endmodule