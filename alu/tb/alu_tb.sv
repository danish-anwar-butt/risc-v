`timescale 1ns/1ps
module alu_tb;

localparam width = 32;

logic [width-1 : 0]  opa = 32'd0;
logic [width-1 : 0]  opb = 32'd0;
logic [3 : 0]        op = 4'd0;
wire [width-1 : 0]   result;
wire                 zero;

alu DUT(
    .a(opa),
    .b(opb),
    .op (op),
    .result(result),
    .zero(zero)
);

initial begin
    $timeformat(-9, 2, " ns:", 10);
    $monitor("At %t  opa=%b opb=%b op=%b result=%b  Zero=%b",
                $time, opa, opb, op, result, zero);
end

initial begin
           opa = 32'd0;    opb = 32'd0; op = 4'd0;
    #10    opa = 32'd22;    opb = 32'd31; op = 4'd0;
    #10    opa = 32'd21;    opb = 32'd31; op = 4'd0;
    $stop;
end

endmodule