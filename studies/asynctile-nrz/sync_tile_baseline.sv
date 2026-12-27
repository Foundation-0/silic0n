// Clocked tile: operands registered on every cycle, accumulator updated on every cycle.
module sync_tile_baseline #(parameter K = 4) (input wire clk, input wire rst_n,
                           input wire [8*K-1:0] a, input wire [8*K-1:0] b, output reg [19:0] acc);
  reg [8*K-1:0] ar, br;
  wire [19:0] s;
  dp_plain #(.K(K)) u_dp (.a(ar), .b(br), .acc(acc), .s(s));
  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      ar <= '0; br <= '0; acc <= 20'd0;
    end else begin
      ar <= a; br <= b; acc <= s;
    end
endmodule
