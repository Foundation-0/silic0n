// Matched synchronous baseline: registered operands, one-cycle fused multiply-accumulate,
// 16-bit wrap-around accumulator.  Same function, same operand and accumulator state as
// di_mac8_stage, synthesized through the same gate flow and library.
module sync_mac8 (input wire clk, input wire rst_n,
                  input wire [7:0] a, input wire [7:0] b, output reg [15:0] acc);
  reg [7:0] ar, br;
  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      ar <= 0; br <= 0;
    end else begin
      ar <= a;
      br <= b;
    end
  always @(posedge clk or negedge rst_n)
    if (!rst_n) acc <= 16'd0;
    else        acc <= acc + ar * br;
endmodule

// The same accumulator with zero-operand detection gating the accumulator clock enable and
// holding the multiplier operands: the synchronous counterpart of the clockless zero skip.
module sync_mac8_zskip (input wire clk, input wire rst_n,
                        input wire [7:0] a, input wire [7:0] b, output reg [15:0] acc);
  reg [7:0] ar, br;
  reg en;
  wire nz = (|a) & (|b);
  always @(posedge clk or negedge rst_n)
    if (!rst_n) en <= 1'b0;
    else        en <= nz;
  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      ar <= 0; br <= 0;
    end else if (nz) begin
      ar <= a;
      br <= b;
    end
  always @(posedge clk or negedge rst_n)
    if (!rst_n)  acc <= 16'd0;
    else if (en) acc <= acc + ar * br;
endmodule
