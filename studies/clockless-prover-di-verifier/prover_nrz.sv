// Untrusted datapath: eight-lane bundled-data tile with two-phase requests.
// A separate driver checks captured results. Batch residues can collide.
//
//   live token: t1 toggles. x = t1 ^ t1p opens the live operand latches for P arcs.
//               The leading edge of x also clocks the PREVIOUS sum into the accumulator, so operands
//               and accumulator move together and the adder settles once per token.
//               ack follows N arcs after t1.
//   zero token: t0 toggles and answers through HZ buffers. Nothing else moves.
//   row end:    req_f rises: the last sum enters the accumulator, ack_f rises, y may be read.
//               req_f falls: the accumulator is held at zero until the next live token closes.
//
// Each token adds less than 2^19, so accumulator bit 19 falls exactly when the 20-bit sum wraps.
// That edge clocks an 11-bit ripple counter and y = {q, acc} is the full 31-bit row sum.
module spec_ctl #(parameter NZ = 10, parameter P = 6, parameter N = 56, parameter HZ = 2,
                  parameter FS = 14, parameter FP = 6, parameter FA = 20)
                 (input wire rst_n, input wire req_a, input wire req_b, input wire tnz, input wire req_f,
                  output wire x, output wire ck_acc, output wire clr_n, output wire ack, output wire ack_f);
  wire r0, r, tz, d0, d1, t0, t0h, t1, t1p, t1d, w, f0, f1, nf1, pf, pc, idle, live;
  c2 u_join (.a(req_a), .b(req_b), .q(r0));
  dly_line #(.N(NZ)) u_nz (.a(r0), .y(r));
  g_inv u_tz (.a(tnz), .y(tz));
  g_xor u_d0 (.a(r), .b(t1), .y(d0));
  g_xor u_d1 (.a(r), .b(t0), .y(d1));
  dlat_r u_t0 (.rst_n(rst_n), .en(tz),  .d(d0), .q(t0));
  dlat_r u_t1 (.rst_n(rst_n), .en(tnz), .d(d1), .q(t1));
  dly_line #(.N(P)) u_pulse (.a(t1), .y(t1p));
  dly_line #(.N(N-P)) u_dly (.a(t1p), .y(t1d));
  g_xor u_x (.a(t1), .b(t1p), .y(x));
  g_xor u_w (.a(t1p), .b(t1d), .y(w));
  dly_line #(.N(HZ)) u_zhold (.a(t0), .y(t0h));
  g_xor u_ack (.a(t0h), .b(t1d), .y(ack));
  dly_line #(.N(FS)) u_fs (.a(req_f), .y(f0));
  dly_line #(.N(FP)) u_fp (.a(f0), .y(f1));
  g_inv u_nf (.a(f1), .y(nf1));
  g_and u_pf (.a(f0), .b(nf1), .y(pf));
  g_nor u_pc (.a(f0), .b(nf1), .y(pc));
  g_or  u_ck (.a(x), .b(pf), .y(ck_acc));
  g_nor u_live (.a(pc), .b(idle), .y(live));
  g_nor u_idle (.a(w), .b(live), .y(idle));
  g_and u_clr (.a(rst_n), .b(live), .y(clr_n));
  dly_line #(.N(FA)) u_fa (.a(f1), .y(ack_f));
endmodule

module prover_nrz #(parameter K = 8) (input wire rst_n, input wire req_a, input wire req_b, input wire req_f,
                     input wire [8*K-1:0] a, input wire [8*K-1:0] b,
                     output wire ack_a, output wire ack_b, output wire ack_f, output wire [30:0] y);
  wire x, ack, ck_acc, clr_n, tnz;
  wire [K-1:0] nz, en, v;
  wire [8*K-1:0] ar, br;
  wire [19:0] s;
  reg [19:0] acc;
  wire [10:0] q;
  zdet #(.K(K)) u_z (.a(a), .b(b), .nz(nz), .tnz(tnz));
  spec_ctl u_ctl (.rst_n(rst_n), .req_a(req_a), .req_b(req_b), .tnz(tnz), .req_f(req_f),
                  .x(x), .ck_acc(ck_acc), .clr_n(clr_n), .ack(ack), .ack_f(ack_f));
  assign ack_a = ack;
  assign ack_b = ack;
  assign y = {q, acc};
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
  always @(posedge ck_acc or negedge clr_n)
    if (!clr_n) acc <= 20'd0; else acc <= s;
  generate for (i = 0; i < 11; i = i + 1) begin : up
    wire ck, qn;
    reg qr;
    if (i == 0) begin : lo assign ck = acc[19]; end else begin : hi assign ck = q[i-1]; end
    g_inv u_n (.a(qr), .y(qn));
    always @(negedge ck or negedge clr_n) if (!clr_n) qr <= 1'b0; else qr <= qn;
    assign q[i] = qr;
  end endgenerate
endmodule
