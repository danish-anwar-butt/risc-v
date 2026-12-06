`timescale 1ns/1ps
module data_mem_tb;

  localparam int DEPTH = 16;
  localparam int N     = 3000;              // random cycles

  logic        clk   = 1'b0;
  logic        we    = 1'b0;
  logic [3:0]  be    = '0;
  logic [31:0] addr  = '0;
  logic [31:0] wdata = '0;
  wire  [31:0] rdata;                       // memory with no file
  wire  [31:0] rdata_f;                     // memory loaded from the hex file

  data_mem #(.DEPTH_WORDS(DEPTH)) DUT (
    .clk(clk), .we(we), .be(be), .addr(addr), .wdata(wdata), .rdata(rdata)
  );
  data_mem #(.DEPTH_WORDS(DEPTH), .INIT_FILE("sw/mem_test.hex")) DUT_F (
    .clk(clk), .we(we), .be(be), .addr(addr), .wdata(wdata), .rdata(rdata_f)
  );

  logic [31:0] model [DEPTH];               // reference model of the memory
  int errors = 0;
  int checks = 0;

  always #5 clk = ~clk;

  task automatic fail(input string msg);
    errors++;
    if (errors <= 20) $error("%s", msg);    // cap the log
  endtask

  // ------------------------------------------------------------
  // Read every word (we = 0 so nothing is written) and compare
  // ------------------------------------------------------------
  task automatic check_all(input string nm);
    we = 1'b0;
    for (int i = 0; i < DEPTH; i++) begin
      addr = 32'(4*i);
      #1;
      checks++;
      if (rdata !== model[i])
        fail($sformatf("[%s] word %0d got=%h exp=%h", nm, i, rdata, model[i]));
      if ($isunknown(rdata))
        fail($sformatf("[%s] word %0d X/Z", nm, i));
    end
  endtask

  // ------------------------------------------------------------
  // One clock cycle. Inputs change on the falling edge.
  //   before the rising edge: rdata shows the OLD word
  //   after the rising edge:  rdata shows the NEW word
  // ------------------------------------------------------------
  task automatic cycle(input logic we_v, input logic [3:0] be_v,
                       input logic [31:0] a, input logic [31:0] wd,
                       input string nm);
    int idx;
    idx = (a >> 2) % DEPTH;
    @(negedge clk);
    we = we_v;  be = be_v;  addr = a;  wdata = wd;
    #1;
    checks++;
    if (rdata !== model[idx])
      fail($sformatf("[%s] before edge: addr=%h got=%h exp=%h", nm, a, rdata, model[idx]));
    @(posedge clk);
    if (we_v)
      for (int b = 0; b < 4; b++)
        if (be_v[b]) model[idx][8*b +: 8] = wd[8*b +: 8];
    #1;
    checks++;
    if (rdata !== model[idx])
      fail($sformatf("[%s] after edge: addr=%h be=%b got=%h exp=%h",
                     nm, a, be_v, rdata, model[idx]));
  endtask

  // ------------------------------------------------------------
  // Stimulus
  // ------------------------------------------------------------
  logic [31:0] file_exp [DEPTH];
  logic [31:0] a;

  initial begin
    $display("data_mem_tb: start");
    foreach (model[i]) model[i] = 32'd0;

    #1;                                     // let the initial blocks finish

    // 1) Initial contents: zeros, and the file words for the second instance
    check_all("initial zero");

    foreach (file_exp[i]) file_exp[i] = 32'd0;
    file_exp[0] = 32'h0050_0093;  file_exp[1] = 32'h0070_0113;
    file_exp[2] = 32'h0020_81B3;  file_exp[3] = 32'h0030_2023;
    file_exp[4] = 32'h0000_2203;  file_exp[5] = 32'h0000_0063;
    file_exp[6] = 32'h1234_5678;  file_exp[7] = 32'h9ABC_DEF0;
    for (int i = 0; i < DEPTH; i++) begin
      addr = 32'(4*i);
      #1;
      checks++;
      if (rdata_f !== file_exp[i])
        fail($sformatf("[file init] word %0d got=%h exp=%h", i, rdata_f, file_exp[i]));
    end

    // 2) Write every word with a distinct value, then read all back
    for (int i = 0; i < DEPTH; i++)
      cycle(1, 4'b1111, 32'(4*i), 32'hC0DE_0000 | (i << 4) | i, $sformatf("write word %0d", i));
    check_all("after word writes");

    // 3) Byte enables: every one of the 16 patterns on word 3,
    //    starting from all ones each time
    for (int p = 0; p < 16; p++) begin
      cycle(1, 4'b1111, 32'd12, 32'hFFFF_FFFF, "fill word 3");
      cycle(1, p[3:0],  32'd12, 32'h1122_3344, $sformatf("be=%b", p[3:0]));
    end
    check_all("after byte-enable patterns");   // neighbors must be unchanged

    // 4) we = 0 must not write, even with all byte enables set
    cycle(0, 4'b1111, 32'd8, 32'hCAFE_F00D, "no write when we=0");

    // 5) Byte offset inside the address is ignored for reads and writes
    cycle(1, 4'b1111, 32'd14, 32'hAAAA_5555, "write at word 3 + 2");
    cycle(0, 4'b0000, 32'd13, 32'd0,         "read word 3 at +1");

    // 6) Address beyond the memory wraps to the low words
    cycle(1, 4'b1111, 32'(4*DEPTH), 32'h0BAD_CAFE, "wrap to word 0");
    cycle(1, 4'b1111, 32'hFFFF_FFFC, 32'h1357_9BDF, "top address -> last word");
    check_all("after wrap writes");

    // 7) Walking ones into word 5
    for (int b = 0; b < 32; b++)
      cycle(1, 4'b1111, 32'd20, 32'(1) << b, $sformatf("word 5 bit %0d", b));
    check_all("after walking ones");

    // 8) Random sweep; all words compared against the model every 20 cycles
    for (int k = 0; k < N; k++) begin
      if ($urandom_range(3, 0) == 0) a = $urandom;                          // full random, may wrap
      else a = {26'd0, 4'($urandom_range(15, 0)), 2'($urandom_range(3, 0))};
      cycle($urandom, $urandom, a, $urandom, $sformatf("rand %0d", k));
      if (k % 20 == 19) check_all($sformatf("rand sweep @%0d", k));
    end
    check_all("final");

    $display("data_mem_tb: %0d checks, %0d errors", checks, errors);
    if (errors == 0 && checks > 0) $display("TEST PASSED");
    else                           $display("TEST FAILED");
    $finish;
  end

endmodule