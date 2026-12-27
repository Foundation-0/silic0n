// AsyncTile-NRZ: four- or eight-lane bundled-data tile with two-phase transition signalling.
//
// Token protocol. The activation and weight senders place a, b (and tags) on the wires, then each
// toggles its request once. The tile toggles ack once. Data stays stable from request to ack.
//
//   r0 = C(req_a, req_b)      Muller join of the two operand channels
//   r  = r0 after NZ buffers  covers zero detection
//   zero tile:  t0 toggles and ack = t0h ^ t1h answers. No enable moves.
//   live tile:  t1 toggles, one edge travels down N matched buffers to t1d.
//               x = t1 ^ t1d is high during that flight. It opens the live operand latches.
//               The falling edge of x closes them and clocks the accumulator.
//               H more buffers delay ack through latch closure and accumulator feedback settling.
//   HZ buffers on t0 hold ack until the other select latch sees its settled input again.
//
// Invariant when idle: r = t0 ^ t1. Both select latches then hold their own fixed point, so any
// activity on tnz between tokens is harmless.

`ifdef SYNTHESIS
(* blackbox *) module c2     (input wire a, input wire b, output wire q); endmodule
(* blackbox *) module g_xor  (input wire a, input wire b, output wire y); endmodule
(* blackbox *) module g_and  (input wire a, input wire b, output wire y); endmodule
(* blackbox *) module g_inv  (input wire a, output wire y); endmodule
(* blackbox *) module g_buf  (input wire a, output wire y); endmodule
`else
module c2 (input wire a, input wire b, output reg q);
  initial q = 1'b0;
  always @* if (a == b) q = a;
endmodule
module g_xor (input wire a, input wire b, output wire y); assign #1 y = a ^ b; endmodule
module g_and (input wire a, input wire b, output wire y); assign #1 y = a & b; endmodule
module g_inv (input wire a, output wire y); assign #1 y = ~a; endmodule
module g_buf (input wire a, output wire y); assign #1 y = a; endmodule
`endif

// One Muller C decision as four gates. Used only to characterise its switching energy.
module c2_cost (input wire a, input wire b, input wire q, output wire y);
  wire n, o, k;
  assign n = ~(a & b);
  assign o = a | b;
  assign k = ~(q & o);
  assign y = ~(n & k);
endmodule

module dlat_r (input wire rst_n, input wire en, input wire d, output reg q);
  always @* if (!rst_n) q = 1'b0; else if (en) q = d;
endmodule

module dly_line #(parameter N = 1) (input wire a, output wire y);
  wire [N:0] w;
  assign w[0] = a;
  assign y = w[N];
  genvar i;
  generate for (i = 0; i < N; i = i + 1) begin : c
    g_buf u (.a(w[i]), .y(w[i+1]));
  end endgenerate
endmodule

module nrz_ctl #(parameter NZ = 1, parameter N = 1, parameter H = 1, parameter HZ = 0)
                (input wire rst_n, input wire req_a, input wire req_b, input wire tnz,
                 output wire x, output wire ack);
  wire r0, r, tz, d0, d1, t0, t0h, t1, t1d, t1h;
  c2 u_join (.a(req_a), .b(req_b), .q(r0));
  dly_line #(.N(NZ)) u_nz (.a(r0), .y(r));
  g_inv u_tz (.a(tnz), .y(tz));
  g_xor u_d0 (.a(r), .b(t1), .y(d0));
  g_xor u_d1 (.a(r), .b(t0), .y(d1));
  dlat_r u_t0 (.rst_n(rst_n), .en(tz),  .d(d0), .q(t0));
  dlat_r u_t1 (.rst_n(rst_n), .en(tnz), .d(d1), .q(t1));
  dly_line #(.N(N)) u_dly (.a(t1), .y(t1d));
  g_xor u_x (.a(t1), .b(t1d), .y(x));
  dly_line #(.N(H)) u_hold (.a(t1d), .y(t1h));
  dly_line #(.N(HZ)) u_zhold (.a(t0), .y(t0h));
  g_xor u_ack (.a(t0h), .b(t1h), .y(ack));
endmodule

module nrz_core #(parameter K = 4, parameter NZ = 1, parameter N = 1, parameter H = 1, parameter HZ = 0)
                 (input wire rst_n, input wire req_a, input wire req_b,
                  input wire tnz, input wire [K-1:0] nz,
                  input wire [8*K-1:0] a, input wire [8*K-1:0] b,
                  output wire ack_a, output wire ack_b, output reg [19:0] acc);
  wire x, ack;
  wire [K-1:0] en;
  wire [8*K-1:0] ar, br;
  wire [K-1:0] v;
  wire [19:0] s;
  nrz_ctl #(.NZ(NZ), .N(N), .H(H), .HZ(HZ)) u_ctl
    (.rst_n(rst_n), .req_a(req_a), .req_b(req_b), .tnz(tnz), .x(x), .ack(ack));
  assign ack_a = ack;
  assign ack_b = ack;
  genvar k, i;
  generate for (k = 0; k < K; k = k + 1) begin : l
    g_and u_en (.a(x), .b(nz[k]), .y(en[k]));
    dlat_r u_v (.rst_n(rst_n), .en(x), .d(nz[k]), .q(v[k]));
    for (i = 0; i < 8; i = i + 1) begin : o
      dlat_r u_a (.rst_n(rst_n), .en(en[k]), .d(a[8*k+i]), .q(ar[8*k+i]));
      dlat_r u_b (.rst_n(rst_n), .en(en[k]), .d(b[8*k+i]), .q(br[8*k+i]));
    end
  end endgenerate
  dp_masked #(.K(K)) u_dp (.a(ar), .b(br), .v(v), .acc(acc), .s(s));
  always @(negedge x or negedge rst_n)
    if (!rst_n) acc <= 20'd0; else acc <= s;
endmodule

// Raw operands: zero detection is on the tile and NZ covers it.
module asynctile_nrz #(parameter K = 4, parameter NZ = (K == 4 ? 8 : 10),
                      parameter N = (K == 4 ? 62 : 72), parameter H = (K == 4 ? 55 : 64), parameter HZ = 2)
                      (input wire rst_n, input wire req_a, input wire req_b,
                       input wire [8*K-1:0] a, input wire [8*K-1:0] b,
                       output wire ack_a, output wire ack_b, output wire [19:0] acc);
  wire tnz;
  wire [K-1:0] nz;
  zdet #(.K(K)) u_z (.a(a), .b(b), .nz(nz), .tnz(tnz));
  nrz_core #(.K(K), .NZ(NZ), .N(N), .H(H), .HZ(HZ)) u (.rst_n(rst_n), .req_a(req_a), .req_b(req_b), .tnz(tnz), .nz(nz),
    .a(a), .b(b), .ack_a(ack_a), .ack_b(ack_b), .acc(acc));
endmodule

// Tagged operands: the producer supplies tile and lane flags and holds the payload of dead lanes.
module asynctile_nrz_tag #(parameter K = 4, parameter NZ = 1,
                      parameter N = (K == 4 ? 62 : 72), parameter H = (K == 4 ? 55 : 64), parameter HZ = 2)
                          (input wire rst_n, input wire req_a, input wire req_b,
                           input wire tnz, input wire [K-1:0] nz,
                           input wire [8*K-1:0] a, input wire [8*K-1:0] b,
                           output wire ack_a, output wire ack_b, output wire [19:0] acc);
  nrz_core #(.K(K), .NZ(NZ), .N(N), .H(H), .HZ(HZ)) u (.rst_n(rst_n), .req_a(req_a), .req_b(req_b), .tnz(tnz), .nz(nz),
    .a(a), .b(b), .ack_a(ack_a), .ack_b(ack_b), .acc(acc));
endmodule
