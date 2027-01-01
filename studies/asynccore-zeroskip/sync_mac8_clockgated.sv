// Clock-gated synchronous multiply-accumulate with two-level integrated clock gating.
// A root gate stops the whole block unless a nonzero pair is arriving or one is in flight.
// Leaf gates then stop the operand and accumulator registers separately.  On a zero slot the
// only clock pin that toggles is the root gate's own input pin.

// Integrated clock gate: low-transparent enable latch and an AND.  A library cell in silicon.
(* blackbox *)
module icg (input wire ck, input wire en, output wire gck);
`ifndef SYNTHESIS
  reg q;
  always @* if (!ck) q = en;
  assign gck = ck & q;
`endif
endmodule

module sync_mac8_gated_core (input wire clk, input wire rst_n, input wire nz,
                             input wire [7:0] a, input wire [7:0] b, output reg [15:0] acc);
  reg [7:0] ar, br;
  reg en;
  wire ck_root, ck_op, ck_acc;
  icg u_root (.ck(clk),     .en(nz | en), .gck(ck_root));
  icg u_op   (.ck(ck_root), .en(nz),      .gck(ck_op));
  icg u_acc  (.ck(ck_root), .en(en),      .gck(ck_acc));
  always @(posedge ck_root or negedge rst_n)
    if (!rst_n) en <= 1'b0;
    else        en <= nz;
  always @(posedge ck_op or negedge rst_n)
    if (!rst_n) begin
      ar <= 8'd0; br <= 8'd0;
    end else begin
      ar <= a; br <= b;
    end
  always @(posedge ck_acc or negedge rst_n)
    if (!rst_n) acc <= 16'd0;
    else        acc <= acc + ar * br;
endmodule

// Plain operand words: the block detects zero itself.
module sync_mac8_clockgated (input wire clk, input wire rst_n,
                             input wire [7:0] a, input wire [7:0] b, output wire [15:0] acc);
  sync_mac8_gated_core u (.clk(clk), .rst_n(rst_n), .nz((|a) & (|b)), .a(a), .b(b), .acc(acc));
endmodule

// Flagged operands: the producer sends the nonzero flag and holds a and b on zero slots.
// This is the synchronous counterpart of the tagged clockless channel.
module sync_mac8_clockgated_flag (input wire clk, input wire rst_n, input wire nz,
                                  input wire [7:0] a, input wire [7:0] b, output wire [15:0] acc);
  sync_mac8_gated_core u (.clk(clk), .rst_n(rst_n), .nz(nz), .a(a), .b(b), .acc(acc));
endmodule
