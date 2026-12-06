`timescale 1ns/1ps
module pc_tb;

  localparam int N = 2000;                       // random steps
  localparam logic [31:0] RV = 32'h0000_0100;    // non-zero, so the parameter is tested

  logic        clk       = 1'b0;
  logic        rst_n     = 1'b0;
  logic        branch    = 1'b0;
  logic        jump      = 1'b0;
  logic        jalr      = 1'b0;
  logic        br_cond   = 1'b0;
  logic [31:0] imm       = '0;
  logic [31:0] rs1_data  = '0;
  wire  [31:0] pc_o;
  wire  [31:0] pc4_o;

  logic [31:0] exp_pc = RV;      // reference model's PC
  int errors = 0;
  int checks = 0;

  pc #(.RESET_VECTOR(RV)) DUT (
    .clk      (clk),
    .rst_n    (rst_n),
    .branch   (branch),
    .jump     (jump),
    .jalr     (jalr),
    .br_cond  (br_cond),
    .imm      (imm),
    .rs1_data (rs1_data),
    .pc       (pc_o),
    .pc_plus4 (pc4_o)
  );

  always #5 clk = ~clk;

  task automatic fail(input string msg);
    errors++;
    if (errors <= 20) $error("%s", msg);       // cap the log
  endtask

  // ------------------------------------------------------------
  // Reference model, written as plain if-statements (the DUT uses muxes)
  // ------------------------------------------------------------
  function automatic logic [31:0] model_next(
    input logic [31:0] p,
    input logic br, jp, jr, cond,
    input logic [31:0] im, rs1);
    if (jp) begin
      if (jr) return (rs1 + im) & 32'hFFFF_FFFE;   // JALR: clear bit 0
      return p + im;                               // JAL
    end
    if (br && cond) return p + im;                 // taken branch
    return p + 32'd4;                              // normal flow
  endfunction

  // Compare DUT outputs against the model's PC
  task automatic compare(input string nm);
    checks++;
    if (pc_o !== exp_pc)
      fail($sformatf("[%s] pc got=%h exp=%h", nm, pc_o, exp_pc));
    if (pc4_o !== exp_pc + 32'd4)
      fail($sformatf("[%s] pc_plus4 got=%h exp=%h", nm, pc4_o, exp_pc + 32'd4));
    if ($isunknown({pc_o, pc4_o}))
      fail($sformatf("[%s] X/Z on outputs", nm));
  endtask

  // ------------------------------------------------------------
  // One clock cycle: apply inputs on negedge, check after posedge
  // ------------------------------------------------------------
   task automatic step(input logic br, jp, jr, cond,
                      input logic [31:0] im, rs1,
                      input string nm);
    @(negedge clk);
    rst_n = 1'b1;           // no-op normally; releases reset after do_reset
    branch = br;  jump = jp;  jalr = jr;  br_cond = cond;
    imm = im;     rs1_data = rs1;
    exp_pc = model_next(exp_pc, br, jp, jr, cond, im, rs1);
    @(posedge clk);
    #1;
    compare(nm);
  endtask

  // Reset for 2 cycles, with jump and an immediate still active.
  // Reset must win. Reset stays asserted; the next step() releases it.
  task automatic do_reset(input logic jp, input logic [31:0] im, input string nm);
    @(negedge clk);
    rst_n = 1'b0;  jump = jp;  branch = 1'b0;  jalr = 1'b0;  imm = im;
    exp_pc = RV;
    repeat (2) @(posedge clk);
    #1;
    compare(nm);
  endtask
  // ------------------------------------------------------------
  // Random control word, only combinations the decoder can produce
  // ------------------------------------------------------------
  logic [12:0] b13;
  logic [20:0] j21;
  logic [11:0] i12;

  task automatic rand_step(input int k);
    int t = $urandom_range(3, 0);
    logic [31:0] im;
    b13 = $urandom;  b13[0] = 1'b0;
    j21 = $urandom;  j21[0] = 1'b0;
    i12 = $urandom;
    case (t)
      0: step(0, 0, 0, $urandom, $urandom, $urandom, $sformatf("rand%0d normal", k));
      1: begin im = {{19{b13[12]}}, b13};
               step(1, 0, 0, $urandom, im, $urandom, $sformatf("rand%0d branch", k)); end
      2: begin im = {{11{j21[20]}}, j21};
               step(0, 1, 0, $urandom, im, $urandom, $sformatf("rand%0d jal", k)); end
      3: begin im = {{20{i12[11]}}, i12};
               step(0, 1, 1, $urandom, im, $urandom, $sformatf("rand%0d jalr", k)); end
    endcase
  endtask

  // ------------------------------------------------------------
  // Stimulus
  // ------------------------------------------------------------
  initial begin
    $display("pc_tb: start");

    // 1) Reset: pc must take the RESET_VECTOR value
    do_reset(1'b0, '0, "reset");

    // 2) Normal flow: +4 each cycle
    step(0,0,0,0, 32'd0, 32'd0, "normal 1");
    step(0,0,0,0, 32'd0, 32'd0, "normal 2");
    step(0,0,0,0, 32'd0, 32'd0, "normal 3");

    // 3) Branches
    step(1,0,0,1, 32'd8,           32'd0, "branch taken +8");
    step(1,0,0,1, 32'hFFFF_FFF8,   32'd0, "branch taken -8");
    step(1,0,0,0, 32'h0000_0400,   32'd0, "branch not taken, big imm");
    step(0,0,0,1, 32'h0000_0400,   32'd0, "br_cond=1 but not a branch");

    // 4) JAL
    step(0,1,0,0, 32'h0000_0100,   32'd0, "jal +0x100");
    step(0,1,0,0, 32'hFFFF_FF00,   32'd0, "jal -0x100");

    // 5) JALR: target = rs1 + imm, bit 0 cleared, pc ignored
    step(0,1,1,0, 32'd3,           32'h0000_2001, "jalr odd sum -> bit0 cleared");
    step(0,1,1,0, 32'd0,           32'h0000_1001, "jalr rs1 odd");
    step(0,1,1,0, 32'hFFFF_FFFF,   32'h0000_1000, "jalr negative imm (rs1-1, bit0 cleared)");

    // 6) Wrap-around at 2^32
    step(0,1,1,0, 32'd0,           32'hFFFF_FFFC, "jalr to 0xFFFFFFFC");
    step(0,0,0,0, 32'd0,           32'd0,         "normal wraps to 0");
    step(1,0,0,1, 32'hFFFF_FFFC,   32'd0,         "branch below 0 wraps");

    // 7) Reset in the middle of a jump: reset must win
    do_reset(1'b1, 32'h0000_0200, "reset with jump active");
    step(0,0,0,0, 32'd0, 32'd0, "normal after reset");

    // 8) Random sweep, with a reset every 500 steps
    for (int k = 0; k < N; k++) begin
      rand_step(k);
      if (k % 500 == 499) do_reset(1'b1, $urandom, $sformatf("rand reset @%0d", k));
    end

    $display("pc_tb: %0d checks, %0d errors", checks, errors);
    if (errors == 0 && checks > 0) $display("TEST PASSED");
    else                           $display("TEST FAILED");
    $finish;
  end

endmodule