`timescale 1ns/1ps
module rf_tb;

  localparam int N = 3000;                // random cycles

  logic        clk   = 1'b0;
  logic        rst_n = 1'b0;
  logic        we    = 1'b0;
  logic [4:0]  waddr = '0;
  logic [31:0] wdata = '0;
  logic [4:0]  raddr1 = '0;
  logic [4:0]  raddr2 = '0;
  wire  [31:0] rdata1;
  wire  [31:0] rdata2;

  logic [31:0] model [32];                // reference model of the registers
  int errors = 0;
  int checks = 0;

  rf DUT (
    .clk(clk), .rst_n(rst_n),
    .we(we), .waddr(waddr), .wdata(wdata),
    .raddr1(raddr1), .raddr2(raddr2),
    .rdata1(rdata1), .rdata2(rdata2)
  );

  always #5 clk = ~clk;

  task automatic fail(input string msg);
    errors++;
    if (errors <= 20) $error("%s", msg);      // cap the log
  endtask

  // ------------------------------------------------------------
  // Compare both read ports with the model for the current addresses
  // ------------------------------------------------------------
  task automatic check_reads(input string nm);
    logic [31:0] e1, e2;
    e1 = (raddr1 == 5'd0) ? 32'd0 : model[raddr1];
    e2 = (raddr2 == 5'd0) ? 32'd0 : model[raddr2];
    checks++;
    if (rdata1 !== e1)
      fail($sformatf("[%s] port1 x%0d got=%h exp=%h", nm, raddr1, rdata1, e1));
    if (rdata2 !== e2)
      fail($sformatf("[%s] port2 x%0d got=%h exp=%h", nm, raddr2, rdata2, e2));
  endtask

  // ------------------------------------------------------------
  // One clock cycle. Inputs change on the falling edge.
  //   - before the rising edge: reads must show the OLD contents
  //   - after the rising edge:  reads must show the NEW contents
  // ------------------------------------------------------------
  task automatic cycle(input logic we_v, input logic [4:0] wa,
                       input logic [31:0] wd,
                       input logic [4:0] ra1, input logic [4:0] ra2,
                       input string nm);
    @(negedge clk);
    we = we_v;  waddr = wa;  wdata = wd;
    raddr1 = ra1;  raddr2 = ra2;
    #1;
    check_reads($sformatf("%s, before edge", nm));
    @(posedge clk);
    if (we_v && wa != 5'd0) model[wa] = wd;
    #1;
    check_reads($sformatf("%s, after edge", nm));
  endtask

  // Reset with a write attempted at the same time: reset must win
  task automatic do_reset(input string nm);
    @(negedge clk);
    rst_n = 1'b0;  we = 1'b1;  waddr = 5'd7;  wdata = 32'hDEAD_BEEF;
    repeat (2) @(posedge clk);
    #1;
    foreach (model[i]) model[i] = 32'd0;
    for (int i = 0; i < 32; i++) begin        // every register reads 0
      raddr1 = i[4:0];
      raddr2 = 5'(31 - i);
      #1;
      check_reads($sformatf("%s, all zero", nm));
    end
    @(negedge clk);
    rst_n = 1'b1;  we = 1'b0;
  endtask

  // ------------------------------------------------------------
  // Stimulus
  // ------------------------------------------------------------
  initial begin
    $display("rf_tb: start");

    // 1) Reset: x0..x31 all read 0
    do_reset("reset");

    // 2) Write every register with a distinct value
    for (int i = 1; i < 32; i++)
      cycle(1, i[4:0], 32'hA5A5_0000 | (i << 8) | i, 5'd0, 5'd0, $sformatf("write x%0d", i));

    // 3) Read back all of them on both ports (no write)
    for (int i = 0; i < 32; i++)
      cycle(0, 5'd0, 32'd0, i[4:0], 5'(31 - i), $sformatf("readback %0d", i));

    // 4) x0 is hardwired to zero
    cycle(1, 5'd0, 32'hFFFF_FFFF, 5'd0, 5'd0, "write x0 ignored");
    cycle(0, 5'd0, 32'd0,         5'd0, 5'd1, "x0 still zero, x1 intact");

    // 5) we = 0 must not write
    cycle(0, 5'd9, 32'h1234_5678, 5'd9, 5'd9, "no write when we=0");

    // 6) Same register on both ports; read during write sees old value first
    cycle(1, 5'd10, 32'h0000_00AA, 5'd10, 5'd10, "write x10, read x10");
    cycle(1, 5'd10, 32'h0000_00BB, 5'd10, 5'd10, "overwrite x10, read x10");

    // 7) Walking ones into x5 and x31 (no neighbor must change)
    for (int b = 0; b < 32; b++) begin
      cycle(1, 5'd5,  32'(1 << b), 5'd5,  5'd4,  $sformatf("x5 bit%0d", b));
      cycle(1, 5'd31, 32'(1 << b), 5'd31, 5'd30, $sformatf("x31 bit%0d", b));
    end
    cycle(1, 5'd5, 32'hFFFF_FFFF, 5'd5, 5'd6, "x5 all ones");
    cycle(1, 5'd5, 32'h0000_0000, 5'd5, 5'd6, "x5 all zeros");

    // 8) Reset clears everything again
    do_reset("reset 2");

    // 9) Random sweep against the model, with periodic resets
    for (int k = 0; k < N; k++) begin
      logic        we_v;
      logic [4:0]  wa, ra1, ra2;
      we_v = $urandom;
      wa   = $urandom;
      ra1  = ($urandom_range(3, 0) == 0) ? wa : 5'($urandom);   // often same address
      ra2  = ($urandom_range(3, 0) == 0) ? wa : 5'($urandom);
      cycle(we_v, wa, $urandom, ra1, ra2, $sformatf("rand %0d", k));
      if (k % 1000 == 999) do_reset($sformatf("rand reset @%0d", k));
    end

    $display("rf_tb: %0d checks, %0d errors", checks, errors);
    if (errors == 0 && checks > 0) $display("TEST PASSED");
    else                           $display("TEST FAILED");
    $finish;
  end

endmodule