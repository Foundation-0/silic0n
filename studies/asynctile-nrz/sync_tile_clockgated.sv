// Clock-gated tile with two gating levels. The root gate runs only for a live tile or the
// accumulate cycle after one. Leaf gates stop each lane, the lane masks and the accumulator.
(* blackbox *)
module icg (input wire ck, input wire en, output wire gck);
`ifndef SYNTHESIS
  reg q;
  always @* if (!ck) q = en;
  assign gck = ck & q;
`endif
endmodule

module sync_tile_gated_core #(parameter K = 4) (input wire clk, input wire rst_n,
                             input wire tnz, input wire [K-1:0] nz,
                             input wire [8*K-1:0] a, input wire [8*K-1:0] b, output reg [19:0] acc);
  reg [8*K-1:0] ar, br;
  reg [K-1:0] v;
  reg en;
  wire [19:0] s;
  wire ck_root, ck_v, ck_acc, en_d;
  // Keep the new enable outside the closing aperture of the accumulator clock gate.
  g_buf u_hold_en (.a(en), .y(en_d));
  wire [K-1:0] ck_l;
  icg u_root (.ck(clk),     .en(tnz | en), .gck(ck_root));
  icg u_v    (.ck(ck_root), .en(tnz),      .gck(ck_v));
  icg u_acc  (.ck(ck_root), .en(en_d),     .gck(ck_acc));
  dp_masked #(.K(K)) u_dp (.a(ar), .b(br), .v(v), .acc(acc), .s(s));
  always @(posedge ck_root or negedge rst_n)
    if (!rst_n) en <= 1'b0; else en <= tnz;
  always @(posedge ck_v or negedge rst_n)
    if (!rst_n) v <= '0; else v <= nz;
  always @(posedge ck_acc or negedge rst_n)
    if (!rst_n) acc <= 20'd0; else acc <= s;
  genvar k;
  generate for (k = 0; k < K; k = k + 1) begin : l
    icg u_l (.ck(ck_root), .en(nz[k]), .gck(ck_l[k]));
    always @(posedge ck_l[k] or negedge rst_n)
      if (!rst_n) begin
        ar[8*k +: 8] <= 8'd0; br[8*k +: 8] <= 8'd0;
      end else begin
        ar[8*k +: 8] <= a[8*k +: 8]; br[8*k +: 8] <= b[8*k +: 8];
      end
  end endgenerate
endmodule

// Raw operands: zero detection is on the tile.
module sync_tile_clockgated #(parameter K = 4) (input wire clk, input wire rst_n,
                             input wire [8*K-1:0] a, input wire [8*K-1:0] b, output wire [19:0] acc);
  wire tnz;
  wire [K-1:0] nz;
  zdet #(.K(K)) u_z (.a(a), .b(b), .nz(nz), .tnz(tnz));
  sync_tile_gated_core #(.K(K)) u (.clk(clk), .rst_n(rst_n), .tnz(tnz), .nz(nz), .a(a), .b(b), .acc(acc));
endmodule

// Tagged operands: the producer supplies tile and lane flags and holds the payload of dead lanes.
module sync_tile_clockgated_tag #(parameter K = 4) (input wire clk, input wire rst_n, input wire tnz, input wire [K-1:0] nz,
                                 input wire [8*K-1:0] a, input wire [8*K-1:0] b, output wire [19:0] acc);
  sync_tile_gated_core #(.K(K)) u (.clk(clk), .rst_n(rst_n), .tnz(tnz), .nz(nz), .a(a), .b(b), .acc(acc));
endmodule
