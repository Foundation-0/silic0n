// Synchronous baseline: registered operands, one-cycle fused multiply-accumulate and a 16-bit
// wrapping accumulator.  32 flip-flops, all clocked on every cycle.
module sync_mac8_baseline (input wire clk, input wire rst_n,
                           input wire [7:0] a, input wire [7:0] b, output reg [15:0] acc);
  reg [7:0] ar, br;
  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      ar <= 8'd0; br <= 8'd0;
    end else begin
      ar <= a; br <= b;
    end
  always @(posedge clk or negedge rst_n)
    if (!rst_n) acc <= 16'd0;
    else        acc <= acc + ar * br;
endmodule
