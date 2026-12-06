`timescale 1ns/1ps
module inst_mem_tb;

  localparam int DEPTH = 16;
  localparam int N     = 2000;              // random reads
  localparam logic [31:0] NOP = 32'h0000_0013;

  logic [31:0] addr = '0;
  wire  [31:0] rdata_f;                     // memory loaded from the hex file
  wire  [31:0] rdata_n;                     // memory with no file

  inst_mem #(.DEPTH_WORDS(DEPTH), .INIT_FILE("sw/mem_test.hex")) u_f (
    .addr(addr), .rdata(rdata_f)
  );
  inst_mem #(.DEPTH_WORDS(DEPTH)) u_n (
    .addr(addr), .rdata(rdata_n)
  );

  logic [31:0] exp_f [DEPTH];               // expected contents, written here by hand
  int errors = 0;
  int checks = 0;

  task automatic fail(input string msg);
    errors++;
    if (errors <= 20) $error("%s", msg);    // cap the log
  endtask

  // Read one address on both memories and compare with the model
  task automatic check(input logic [31:0] a, input string nm);
    int idx;
    addr = a;
    #1;
    idx = (a >> 2) % DEPTH;                 // word index; low 2 bits ignored, high bits wrap
    checks++;
    if (rdata_f !== exp_f[idx])
      fail($sformatf("[%s] file mem addr=%h got=%h exp=%h", nm, a, rdata_f, exp_f[idx]));
    if (rdata_n !== NOP)
      fail($sformatf("[%s] empty mem addr=%h got=%h exp=%h (NOP)", nm, a, rdata_n, NOP));
    if ($isunknown({rdata_f, rdata_n}))
      fail($sformatf("[%s] addr=%h X/Z on output", nm, a));
  endtask

  initial begin
    $display("inst_mem_tb: start");

    // Expected contents: the 8 words of sw/mem_test.hex, then NOPs
    for (int i = 0; i < DEPTH; i++) exp_f[i] = NOP;
    exp_f[0] = 32'h0050_0093;
    exp_f[1] = 32'h0070_0113;
    exp_f[2] = 32'h0020_81B3;
    exp_f[3] = 32'h0030_2023;
    exp_f[4] = 32'h0000_2203;
    exp_f[5] = 32'h0000_0063;
    exp_f[6] = 32'h1234_5678;
    exp_f[7] = 32'h9ABC_DEF0;

    #1;                                     // let the memories' initial blocks finish

    // 1) Every word, at word-aligned addresses
    for (int i = 0; i < DEPTH; i++) check(32'(4*i), $sformatf("word %0d", i));

    // 2) Byte offsets inside a word must not change the result
    for (int i = 0; i < DEPTH; i++)
      for (int k = 1; k < 4; k++)
        check(32'(4*i + k), $sformatf("word %0d +%0d", i, k));

    // 3) Addresses beyond the memory wrap around
    for (int i = 0; i < DEPTH; i++) check(32'(4*(DEPTH + i)), $sformatf("wrap %0d", i));
    check(32'hFFFF_FFFC, "top of address space");
    check(32'h0000_0000, "address 0 again");

    // 4) Walking ones on the address: each address bit is decoded correctly
    for (int b = 0; b < 32; b++) check(32'(1) << b, $sformatf("addr bit %0d", b));

    // 5) Random addresses, changing back to back (the read is combinational)
    for (int k = 0; k < N; k++) check($urandom, $sformatf("rand %0d", k));

    $display("inst_mem_tb: %0d checks, %0d errors", checks, errors);
    if (errors == 0 && checks > 0) $display("TEST PASSED");
    else                           $display("TEST FAILED");
    $finish;
  end

endmodule