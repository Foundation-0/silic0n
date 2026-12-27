// Trusted verifier: four-phase, independent links between slices, atomic local forks, no carry chain.
//
// State: W radix-2 digits d_j in {0,1,2}, each stored one-hot in q0,q1,q2. The value is
//   D = sum d_j 2^j  modulo M = 2^W - 1.
// Token on the operand channel, one symbol per slice, all wires low between tokens:
//   add: x0[j] or x1[j] high for every j      D <- D + X
//   dbl: the single wire dbl high             D <- 2 D       (digits rotate by one place)
// Slice j computes d_j + x_j = s + 2c and hands c to slice j+1. The new digit is s_j + c_(j-1).
// Reset loads d_j = 1 everywhere. That state is the only reachable encoding of D = 0 (mod M).
// The top slice exposes its digit on r0,r1,r2 during dbl, so W doublings read the state out.
//
// Slice cycle: operand up, s and c fire, master pair ms,mc loads, done up, global ack up,
//              operand down, s and c fall, tr fires, digit latch q copies the master, done down, ack down.
module vslice (input wire rst, input wire x0, input wire x1, input wire xd,
               input wire cit, input wire cif, input wire zit, input wire zif,
               output wire ct, output wire cf, output wire zt, output wire y0, output wire y1, output wire y2,
               output wire dn);
  wire q0, q1, q2;
  // one-hot minterms of digit and operand
  wire m00, m01, m02, m10, m11, m12;
  g_and u_m00 (.a(q0), .b(x0), .y(m00));
  g_and u_m01 (.a(q1), .b(x0), .y(m01));
  g_and u_m02 (.a(q2), .b(x0), .y(m02));
  g_and u_m10 (.a(q0), .b(x1), .y(m10));
  g_and u_m11 (.a(q1), .b(x1), .y(m11));
  g_and u_m12 (.a(q2), .b(x1), .y(m12));
  g_and u_y0  (.a(q0), .b(xd), .y(y0));
  g_and u_y1  (.a(q1), .b(xd), .y(y1));
  g_and u_y2  (.a(q2), .b(xd), .y(y2));
  // sum rails, joined with the digit forwarded by the lower neighbour on dbl
  wire st0, st1, st, sf0, sf1, sf;
  g_or u_st0 (.a(m01), .b(m10), .y(st0));
  g_or u_st1 (.a(m12), .b(zit), .y(st1));
  g_or u_st  (.a(st0), .b(st1), .y(st));
  g_or u_sf0 (.a(m00), .b(m02), .y(sf0));
  g_or u_sf1 (.a(m11), .b(zif), .y(sf1));
  g_or u_sf  (.a(sf0), .b(sf1), .y(sf));
  // carry rails to the upper neighbour
  wire ct0, ct1, cf0, cf1, cf2;
  g_or u_ct0 (.a(m02), .b(m11), .y(ct0));
  g_or u_ct1 (.a(m12), .b(y2),  .y(ct1));
  g_or u_ct  (.a(ct0), .b(ct1), .y(ct));
  g_or u_cf0 (.a(m00), .b(m01), .y(cf0));
  g_or u_cf1 (.a(y0),  .b(y1),  .y(cf1));
  g_or u_cf2 (.a(m10), .b(cf1), .y(cf2));
  g_or u_cf  (.a(cf0), .b(cf2), .y(cf));
  g_or u_zt  (.a(y1),  .b(y2),  .y(zt));
  // master pairs and their write check
  wire mst, msf, mct, mcf, ks0, ks1, ks, kc0, kc1, kc, wm;
  g_nor u_mst (.a(sf),  .b(msf), .y(mst));
  g_nor u_msf (.a(st),  .b(mst), .y(msf));
  g_nor u_mct (.a(cif), .b(mcf), .y(mct));
  g_nor u_mcf (.a(cit), .b(mct), .y(mcf));
  g_and u_ks0 (.a(st),  .b(mst), .y(ks0));
  g_and u_ks1 (.a(sf),  .b(msf), .y(ks1));
  g_or  u_ks  (.a(ks0), .b(ks1), .y(ks));
  g_and u_kc0 (.a(cit), .b(mct), .y(kc0));
  g_and u_kc1 (.a(cif), .b(mcf), .y(kc1));
  g_or  u_kc  (.a(kc0), .b(kc1), .y(kc));
  c2    u_wm  (.a(ks),  .b(kc),  .q(wm));
  // local sequencer: tr rises only after the sum and carry rails have returned to zero and the local
  // dbl pin is low. Without the dbl pin a slow branch of dbl would see the new digit (hazard.py finds it).
  wire done, dnb, tr, wq;
  g_nor u_dnb  (.a(wm),  .b(done), .y(dnb));
  g_nor u_done (.a(wq),  .b(dnb),  .y(done));
  g_nor3 u_tr  (.a(dnb), .b(wm), .c(xd), .y(tr));
  // transfer plane and digit latch
  wire tst, tsf, t0, t1a, t1b, t1r, t1, t2;
  g_and u_tst (.a(mst), .b(tr), .y(tst));
  g_and u_tsf (.a(msf), .b(tr), .y(tsf));
  g_and u_t0  (.a(tsf), .b(mcf), .y(t0));
  g_and u_t1a (.a(tst), .b(mcf), .y(t1a));
  g_and u_t1b (.a(tsf), .b(mct), .y(t1b));
  g_and u_t2  (.a(tst), .b(mct), .y(t2));
  g_or  u_t1r (.a(t1a), .b(rst), .y(t1r));
  g_or  u_t1  (.a(t1r), .b(t1b), .y(t1));
  g_nor4 u_q0 (.a(t1), .b(t2), .c(q1), .d(q2), .y(q0));
  g_nor4 u_q1 (.a(t0), .b(t2), .c(q0), .d(q2), .y(q1));
  g_nor4 u_q2 (.a(t0), .b(t1), .c(q0), .d(q1), .y(q2));
  wire k0, k1, k2, k01;
  g_and u_k0  (.a(t0), .b(q0), .y(k0));
  g_and u_k1  (.a(t1), .b(q1), .y(k1));
  g_and u_k2  (.a(t2), .b(q2), .y(k2));
  g_or  u_k01 (.a(k0), .b(k1), .y(k01));
  g_or  u_wq  (.a(k01), .b(k2), .y(wq));
  g_or  u_dn  (.a(done), .b(wq), .y(dn));
endmodule

// Balanced Muller tree over N completion wires, stored as a heap: node i joins nodes 2i and 2i+1.
module ctree #(parameter N = 31) (input wire [N-1:0] d, output wire y);
  wire [2*N-1:1] h;
  assign h[2*N-1:N] = d;
  assign y = h[1];
  genvar i;
  generate for (i = 1; i < N; i = i + 1) begin : n
    c2 u (.a(h[2*i]), .b(h[2*i+1]), .q(h[i]));
  end endgenerate
endmodule

module verifier_di #(parameter W = 31) (input wire rst, input wire [W-1:0] x0, input wire [W-1:0] x1, input wire dbl,
                     output wire ack, output wire r0, output wire r1, output wire r2);
  wire [W-1:0] ct, cf, zt, y0, y1, y2, dn;
  genvar j;
  generate for (j = 0; j < W; j = j + 1) begin : s
    localparam L = (j + W - 1) % W;
    vslice u (.rst(rst), .x0(x0[j]), .x1(x1[j]), .xd(dbl), .cit(ct[L]), .cif(cf[L]), .zit(zt[L]), .zif(y0[L]),
              .ct(ct[j]), .cf(cf[j]), .zt(zt[j]), .y0(y0[j]), .y1(y1[j]), .y2(y2[j]), .dn(dn[j]));
  end endgenerate
  ctree #(.N(W)) u_tree (.d(dn), .y(ack));
  assign r0 = y0[W-1];
  assign r1 = y1[W-1];
  assign r2 = y2[W-1];
endmodule

// Row result capture. The value that leaves on yt,yf is the value that is stored, checked and released.
module capture #(parameter W = 31) (input wire [W-1:0] y, input wire go, output wire [W-1:0] yt, output wire [W-1:0] yf);
  genvar i;
  generate for (i = 0; i < W; i = i + 1) begin : c
    saff u (.d(y[i]), .go(go), .t(yt[i]), .f(yf[i]));
  end endgenerate
endmodule

// One untrusted datapath with a private verifier.
module proof_tile (input wire rst_n, input wire req_a, input wire req_b, input wire req_f,
                   input wire [63:0] a, input wire [63:0] b, output wire ack_a, output wire ack_b, output wire ack_f,
                   input wire go, output wire [30:0] yt, output wire [30:0] yf,
                   input wire vrst, input wire [30:0] x0, input wire [30:0] x1, input wire dbl,
                   output wire vack, output wire r0, output wire r1, output wire r2);
  wire [30:0] y;
  prover_nrz u_p (.rst_n(rst_n), .req_a(req_a), .req_b(req_b), .req_f(req_f), .a(a), .b(b),
                  .ack_a(ack_a), .ack_b(ack_b), .ack_f(ack_f), .y(y));
  capture u_c (.y(y), .go(go), .yt(yt), .yf(yf));
  verifier_di u_v (.rst(vrst), .x0(x0), .x1(x1), .dbl(dbl), .ack(vack), .r0(r0), .r1(r1), .r2(r2));
endmodule
