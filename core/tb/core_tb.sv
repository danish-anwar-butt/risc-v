`timescale 1ns/1ps
module core_tb;
  import ctrl_pkg::*;
  import alu_pkg::*;

  logic clk = 0;
  logic rst_n = 0;

  int errors = 0;
  int checks = 0;

  core DUT (.clk(clk), 
            .rst_n(rst_n));


  // ------------------------------------------------------------
  // Stimulus
  // ------------------------------------------------------------
  int legal_count;

  initial begin
    $display("core_tb: start");

    $finish;
  end

endmodule