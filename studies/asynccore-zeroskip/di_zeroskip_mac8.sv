// AsyncCore-ZeroSkip: clockless 8x8 multiply-accumulate with a one-rail zero token and a
// nibble-width token.  acc_next = (acc + a*b) mod 2^16.
//
// Encoding.  A radix-4 digit is a 1-of-4 code (rail v high means value v), least significant
// digit first.  A carry is dual rail ({one, zero}).  All rails low is the spacer.
// Protocol.  Four phases: spacer -> DATA -> done=1 -> spacer -> done=0.  No clock.
//
//   op[0]  ZERO    a==0 or b==0.  No other input moves.  The accumulator store keeps its word.
//   op[1]  NARROW  a<16 and b<16.  Digits 0..1 of a and b and digits 0..3 of acc arrive.
//                  Digit k>=4 of acc arrives only after acc_req[k-4] rises, that is, only
//                  when a carry reaches it, and leaves after acc_req[k-4] falls.
//   op[2]  WIDE    every digit of a, b and acc arrives.
//
// An output digit that stays at spacer means "unchanged": the store keeps that digit.
//
// di_zeroskip_mac8  the multiply-accumulate core
// di_zs_encode      converts plain 1-of-4 operand words to the tagged channel
//
// Build with both netlists/*_rx.sv. Default is the checked receiver mapping.
// ZEROSKIP_MAP is private to the mapping pass. It contains unbound timing directives.
// Bind c2 and di_rx as atomic library cells. The feedback model is for simulation
// and cost characterization only. Hold spacer to quiescence before first use.
`ifndef ZEROSKIP_MAP
  `define ZEROSKIP_RX
`endif
`ifdef SYNTHESIS
  `ifndef ZEROSKIP_MAP
    `define ZS_ATOMIC
  `endif
`endif

// Muller C-element: output rises when both inputs are 1, falls when both are 0.
`ifdef ZS_ATOMIC
(* blackbox *)
`endif
(* keep_hierarchy *)
module c2 (input wire a, input wire b, output wire q);
`ifndef ZS_ATOMIC
  assign q = (a & b) | (q & (a | b));
`endif
endmodule

// Protected mapping primitive.  A tapped pin is one buffered node that is both the local
// C input and the driver of the outgoing return wire.  Keep it atomic in layout.
`ifdef ZS_ATOMIC
(* blackbox *)
`endif
(* keep_hierarchy *)
module di_rx #(parameter TAP_A = 1, parameter TAP_B = 1)
  (input wire a, input wire b, output wire q, output wire ra, output wire rb);
`ifndef ZS_ATOMIC
  wire ia, ib;
  generate
    if (TAP_A) begin : la buf (ia, a); assign ra = ia;   end
    else       begin : da assign ia = a; assign ra = 1'b0; end
    if (TAP_B) begin : lb buf (ib, b); assign rb = ib;   end
    else       begin : db assign ib = b; assign rb = 1'b0; end
  endgenerate
  c2 decision (.a(ia), .b(ib), .q(q));
`endif
endmodule

`ifdef ZEROSKIP_RX
// Cells used by the generated structural netlists.
(* keep_hierarchy *) module zs_and  (input wire a, input wire b, output wire y); assign y = a & b;    endmodule
(* keep_hierarchy *) module zs_or   (input wire a, input wire b, output wire y); assign y = a | b;    endmodule
(* keep_hierarchy *) module zs_nand (input wire a, input wire b, output wire y); assign y = ~(a & b); endmodule
(* keep_hierarchy *) module zs_nor  (input wire a, input wire b, output wire y); assign y = ~(a | b); endmodule
(* keep_hierarchy *) module zs_not  (input wire a, output wire y);               assign y = ~a;       endmodule
(* keep_hierarchy *) module zs_buf  (input wire a, output wire y);               assign y = a;        endmodule
`else
// Mapping directives.  They carry no logic.
// di_code: the rails r form a 1-of-n code that holds DATA exactly when some `when` is high.
(* blackbox, keep *)
module di_code #(parameter W = 4) (input wire [W-1:0] r, input wire [1:0] when);
endmodule
// di_excl: r[1] and r[0] are never high together (proved globally, used by local lemmas).
(* blackbox, keep *)
module di_excl (input wire [1:0] r);
endmodule
// di_anchor: q follows d once every receipt of the groups with the same `when` has arrived.
(* blackbox, keep *)
module di_anchor (input wire d, input wire [1:0] when, output wire q);
endmodule

// Validity of one code group.  The boundary keeps logic optimization from rebuilding the OR
// out of nodes that bypass the published rail.  The flow opens it only after mapping.
(* keep_hierarchy, di_boundary *)
module di_valid #(parameter W = 4) (input wire [W-1:0] d, output wire v);
  assign v = |d;
endmodule

// Joint completion of N signals: a tree of N-1 C-elements (heap order).
module di_ctree #(parameter N = 2) (input wire [N-1:0] v, output wire done);
  wire [2*N-1:1] t;
  assign t[2*N-1:N] = v;
  genvar k;
  generate
    for (k = 1; k < N; k = k + 1) begin : node
      c2 u (.a(t[2*k]), .b(t[2*k+1]), .q(t[k]));
    end
  endgenerate
  assign done = t[1];
endmodule

// Pass each rail of d only when g fires.
module di_gate #(parameter W = 4) (input wire [W-1:0] d, input wire g, output wire [W-1:0] q);
  genvar i;
  generate
    for (i = 0; i < W; i = i + 1) begin : r
      c2 u (.a(d[i]), .b(g), .q(q[i]));
    end
  endgenerate
endmodule

// Radix-4 digit adder: x + y + ci = s + 4*co.  YMAX bounds y, so impossible minterms are not
// built.  Only x+y==3 waits for ci to decide the carry.
module di_digit_add #(parameter CIN = 1, parameter COUT = 1, parameter YMAX = 3)
  (input wire [1:0] when, input wire [3:0] x, input wire [3:0] y, input wire [1:0] ci,
   output wire [3:0] s, output wire [1:0] co);
  wire [15:0] m;
  genvar i, j;
  generate
    for (i = 0; i < 4; i = i + 1) begin : mx
      for (j = 0; j < 4; j = j + 1) begin : my
        if (j <= YMAX) begin : on  c2 u (.a(x[i]), .b(y[j]), .q(m[4*i+j])); end
        else           begin : off assign m[4*i+j] = 1'b0; end
      end
    end
  endgenerate
  wire [6:0] t;                // t[v] is high exactly when x + y == v
  assign t[0] = m[0];
  assign t[1] = m[1] | m[4];
  assign t[2] = m[2] | m[5] | m[8];
  assign t[3] = m[3] | m[6] | m[9] | m[12];
  assign t[4] = m[7] | m[10] | m[13];
  assign t[5] = m[11] | m[14];
  assign t[6] = m[15];
  wire [3:0] r = {t[3], t[2] | t[6], t[1] | t[5], t[0] | t[4]};
  wire kill = t[0] | t[1] | t[2];
  wire gen  = t[4] | t[5] | t[6];
  di_code #(.W(4)) kx (.r(x), .when(when));
  di_code #(.W(4)) ks (.r(s), .when(when));
  generate
    if (YMAX == 1) begin : y2 di_code #(.W(2)) ky (.r(y[1:0]), .when(when)); end
    else           begin : y4 di_code #(.W(4)) ky (.r(y), .when(when)); end
    if (CIN) begin : with_cin
      wire [3:0] h0, h1;
      genvar v;
      for (v = 0; v < 4; v = v + 1) begin : sd
        c2 u0 (.a(r[v]), .b(ci[0]), .q(h0[v]));
        c2 u1 (.a(r[v]), .b(ci[1]), .q(h1[v]));
      end
      assign s = h0 | {h1[2:0], h1[3]};
      assign co = COUT ? {gen | h1[3], kill | h0[3]} : 2'b00;
      di_code #(.W(4)) kr (.r(r), .when(when));
      di_code #(.W(2)) kc (.r(ci), .when(when));
    end else begin : no_cin
      assign s = r;
      assign co = COUT ? {gen, kill | t[3]} : 2'b00;
    end
    if (COUT) begin : with_co di_code #(.W(2)) ko (.r(co), .when(when)); end
  endgenerate
endmodule

// Multiples of a D-digit multiplicand: d2 = 2a and d3 = 3a, D+1 digits each.
module di_multiples #(parameter D = 2)
  (input wire [1:0] when, input wire [4*D-1:0] a,
   output wire [4*D+3:0] d2, output wire [4*D+3:0] d3);
  wire [D-1:0] lo0, lo1, hi0, hi1;
  wire [3*D+2:0] k;            // 1-of-3 carries of the 3a chain, k[3*i +: 3] into digit i
  assign k[2:0] = 3'b000;
  genvar i;
  generate
    for (i = 0; i < D; i = i + 1) begin : bits
      assign lo0[i] = a[4*i]   | a[4*i+2];
      assign lo1[i] = a[4*i+1] | a[4*i+3];
      assign hi0[i] = a[4*i]   | a[4*i+1];
      assign hi1[i] = a[4*i+2] | a[4*i+3];
      di_code #(.W(4)) ka (.r(a[4*i +: 4]), .when(when));
      di_code #(.W(2)) kl (.r({lo1[i], lo0[i]}), .when(when));
      di_code #(.W(2)) kh (.r({hi1[i], hi0[i]}), .when(when));
    end
    for (i = 1; i < D; i = i + 1) begin : dig
      // 2a: low bit of digit i, high bit of digit i-1
      c2 u0 (.a(lo0[i]), .b(hi0[i-1]), .q(d2[4*i]));
      c2 u1 (.a(lo0[i]), .b(hi1[i-1]), .q(d2[4*i+1]));
      c2 u2 (.a(lo1[i]), .b(hi0[i-1]), .q(d2[4*i+2]));
      c2 u3 (.a(lo1[i]), .b(hi1[i-1]), .q(d2[4*i+3]));
      // 3a: 3*digit + carry; digits 0 and 3 decide the carry early
      wire [11:0] x;           // x[3*u+c]
      genvar u, c;
      for (u = 0; u < 4; u = u + 1) begin : mu
        for (c = 0; c < 3; c = c + 1) begin : mc
          c2 m (.a(a[4*i+u]), .b(k[3*i+c]), .q(x[3*u+c]));
        end
      end
      assign d3[4*i]   = x[0] | x[4] | x[8];
      assign d3[4*i+1] = x[1] | x[5] | x[9];
      assign d3[4*i+2] = x[2] | x[6] | x[10];
      assign d3[4*i+3] = x[3] | x[7] | x[11];
      assign k[3*i+3] = a[4*i] | x[3];
      assign k[3*i+4] = x[4] | x[5] | x[6] | x[7];
      assign k[3*i+5] = x[8] | a[4*i+3];
    end
    for (i = 1; i <= D; i = i + 1) begin : kk
      di_code #(.W(3)) kk (.r(k[3*i +: 3]), .when(when));
    end
    for (i = 0; i <= D; i = i + 1) begin : kd
      di_code #(.W(4)) k2 (.r(d2[4*i +: 4]), .when(when));
      di_code #(.W(4)) k3 (.r(d3[4*i +: 4]), .when(when));
    end
  endgenerate
  assign d2[3:0]        = {1'b0, lo1[0], 1'b0, lo0[0]};
  assign d2[4*D+3:4*D]  = {2'b00, hi1[D-1], hi0[D-1]};
  assign d3[3:0]        = {a[1], a[2], a[3], a[0]};
  assign k[5:3]         = {a[3], a[2], a[0] | a[1]};
  assign d3[4*D+3:4*D]  = {1'b0, k[3*D+2:3*D]};
endmodule

// One partial-product row: digit b times a, selected from {0, a, 2a, 3a}.
module di_pp_row #(parameter D = 2)
  (input wire [1:0] when, input wire [3:0] b, input wire [4*D-1:0] a,
   input wire [4*D+3:0] d2, input wire [4*D+3:0] d3, output wire [4*D+3:0] pp);
  di_code #(.W(4)) kb (.r(b), .when(when));
  genvar i;
  generate
    for (i = 0; i < 4*D + 4; i = i + 1) begin : r
      wire q1, q2, q3, z;
      if (i < 4*D) begin : g1 c2 u (.a(a[i]), .b(b[1]), .q(q1)); end
      else         begin : n1 assign q1 = 1'b0; end
      if (i != 1 && i != 3 && i < 4*D + 2) begin : g2 c2 u (.a(d2[i]), .b(b[2]), .q(q2)); end
      else         begin : n2 assign q2 = 1'b0; end
      if (i < 4*D + 3) begin : g3 c2 u (.a(d3[i]), .b(b[3]), .q(q3)); end
      else         begin : n3 assign q3 = 1'b0; end
      // digit value 0: forced early by b=0, and in the top digit also by b=1
      if (i == 4*D)        begin : z4 assign z = b[0] | b[1]; end
      else if (i % 4 == 0) begin : z0 assign z = b[0]; end
      else                 begin : zn assign z = 1'b0; end
      assign pp[i] = (z | q1) | (q2 | q3);
    end
  endgenerate
endmodule

// Carry-save row: x[LO..LO+D] + pp + saved carries; the other digits pass through.
module di_csa_row #(parameter LO = 0, parameter D = 2, parameter [8:0] CI = 9'd0)
  (input wire [1:0] when, input wire [31:0] x, input wire [4*D+3:0] pp, input wire [17:0] c,
   output wire [31:0] s, output wire [17:0] co);
  genvar i;
  generate
    for (i = 0; i < 9; i = i + 1) begin : dig
      if (i >= LO && i <= LO + D) begin : add
        di_digit_add #(.CIN(CI[i]), .COUT(i != 7), .YMAX(i == LO + D ? 2 : 3)) u
          (.when(when), .x(x[4*i +: 4]), .y(pp[4*(i-LO) +: 4]), .ci(c[2*i +: 2]),
           .s(s[4*i +: 4]), .co(co[2*i+3 -: 2]));
      end else begin : pass
        if (i < 8) begin : p assign s[4*i +: 4] = x[4*i +: 4]; end
        if (i < 8) begin : q
          if (i + 1 <= LO || i + 1 > LO + D + 1)
            assign co[2*i+3 -: 2] = (i + 1 < LO || i + 1 > LO + D) ? c[2*i+3 -: 2] : 2'b00;
        end
      end
    end
  endgenerate
  assign co[1:0] = 2'b00;
endmodule
`endif

module di_zeroskip_mac8
  (input wire [2:0] op, input wire [15:0] a, input wire [15:0] b, input wire [31:0] acc,
   output wire [31:0] acc_next, output wire [3:0] acc_req, output wire done);
`ifdef ZEROSKIP_RX
  di_zeroskip_mac8_rx checked (.op(op), .a(a), .b(b), .acc(acc), .acc_next(acc_next),
                               .acc_req(acc_req), .done(done));
`else
  wire zero = op[0], narrow = op[1], wide = op[2];
  wire [1:0] act = {wide, narrow}, w = {1'b0, wide};
  genvar i;
  di_code #(.W(3)) kop (.r(op), .when(2'b01));
  di_code #(.W(1)) kna (.r(narrow), .when({1'b0, narrow}));
  di_code #(.W(1)) kwi (.r(wide), .when(w));

  // ---- low lane: acc[7:0] + a[3:0]*b[3:0], shared by narrow and wide operations
  wire [11:0] l2, l3, lp0, lp1;
  wire [31:0] lx1, lx2;
  wire [17:0] lc1, lc2;
  di_multiples #(.D(2)) lm (.when(act), .a(a[7:0]), .d2(l2), .d3(l3));
  di_pp_row #(.D(2)) lr0 (.when(act), .b(b[3:0]), .a(a[7:0]), .d2(l2), .d3(l3), .pp(lp0));
  di_pp_row #(.D(2)) lr1 (.when(act), .b(b[7:4]), .a(a[7:0]), .d2(l2), .d3(l3), .pp(lp1));
  di_csa_row #(.LO(0), .D(2), .CI(9'b000000000)) la0 (.when(act), .x({16'b0, acc[15:0]}),
    .pp(lp0), .c(18'b0), .s(lx1), .co(lc1));
  di_csa_row #(.LO(1), .D(2), .CI(9'b000001110)) la1 (.when(act), .x(lx1),
    .pp(lp1), .c(lc1), .s(lx2), .co(lc2));
  wire [15:0] t;               // digits 0..3 of the low sum
  wire [1:0] lr, lf, cy;       // ripple into digit 3, ripple out of digit 3, carry into digit 4
  assign t[7:0] = lx2[7:0];
  di_digit_add #(.CIN(0), .YMAX(1)) lf2 (.when(act), .x(lx2[11:8]), .y({2'b00, lc2[5:4]}),
    .ci(2'b00), .s(t[11:8]), .co(lr));
  di_digit_add #(.CIN(1), .YMAX(1)) lf3 (.when(act), .x(lx2[15:12]), .y({2'b00, lc2[7:6]}),
    .ci(lr), .s(t[15:12]), .co(lf));
  // the low sum is below 512, so the saved carry and the ripple are never both one
  wire cy00, cy01, cy10;
  c2 ucy0 (.a(lc2[8]), .b(lf[0]), .q(cy00));
  c2 ucy1 (.a(lc2[8]), .b(lf[1]), .q(cy01));
  c2 ucy2 (.a(lc2[9]), .b(lf[0]), .q(cy10));
  assign cy = {cy01 | cy10, cy00};
  di_excl xcy (.r({lc2[9], lf[1]}));
  di_code #(.W(2)) kcy (.r(cy), .when(act));

  // ---- narrow exit: digits 2..3 leave, a carry walks up only as far as it propagates
  wire [7:0] tn;
  wire nstop;
  wire [4:0] req;              // req[k]: a carry enters digit 4+k
  di_gate #(.W(8)) gtn (.d(t[15:8]), .g(narrow), .q(tn));
  c2 ucn0 (.a(cy[0]), .b(narrow), .q(nstop));
  c2 ucn1 (.a(cy[1]), .b(narrow), .q(req[0]));
  di_code #(.W(2)) kcn (.r({req[0], nstop}), .when({1'b0, narrow}));
  di_code #(.W(4)) kt2 (.r(tn[3:0]), .when({1'b0, narrow}));
  di_code #(.W(4)) kt3 (.r(tn[7:4]), .when({1'b0, narrow}));
  wire [15:0] inc;             // inc[4*k+v]: digit 4+k held v and receives a carry
  generate
    for (i = 0; i < 4; i = i + 1) begin : up
      di_gate #(.W(4)) g (.d(acc[16+4*i +: 4]), .g(req[i]), .q(inc[4*i +: 4]));
      assign req[i+1] = inc[4*i+3];
      di_code #(.W(1)) kq (.r(req[i]), .when({1'b0, req[i]}));
      di_code #(.W(4)) ki (.r(inc[4*i +: 4]), .when({1'b0, req[i]}));
      di_code #(.W(4)) ka (.r(acc[16+4*i +: 4]), .when({wide, req[i]}));
      di_anchor aq (.d(req[i]), .when({1'b0, req[i]}), .q(acc_req[i]));
    end
  endgenerate

  // ---- wide lane: everything that involves a[7:4], b[7:4] or a full upper accumulator
  wire [7:0] ga, gb;
  wire [31:0] wx [0:4];
  wire [17:0] wc [0:4];
  di_gate #(.W(8))  gga (.d(a[7:0]), .g(wide), .q(ga));
  di_gate #(.W(8))  ggb (.d(b[7:0]), .g(wide), .q(gb));
  di_gate #(.W(8))  gtw (.d(t[15:8]), .g(wide), .q(wx[0][15:8]));
  di_gate #(.W(16)) gac (.d(acc[31:16]), .g(wide), .q(wx[0][31:16]));
  di_gate #(.W(2))  gcy (.d(cy), .g(wide), .q(wc[0][9:8]));
  assign wx[0][7:0] = 8'b0;
  assign wc[0][7:0] = 8'b0;
  assign wc[0][17:10] = 8'b0;
  wire [11:0] h2, h3, wp0, wp1;
  wire [19:0] f2, f3, wp2, wp3;
  di_multiples #(.D(2)) hm (.when(w), .a(a[15:8]), .d2(h2), .d3(h3));
  di_multiples #(.D(4)) fm (.when(w), .a({a[15:8], ga}), .d2(f2), .d3(f3));
  di_pp_row #(.D(2)) wr0 (.when(w), .b(gb[3:0]), .a(a[15:8]), .d2(h2), .d3(h3), .pp(wp0));
  di_pp_row #(.D(2)) wr1 (.when(w), .b(gb[7:4]), .a(a[15:8]), .d2(h2), .d3(h3), .pp(wp1));
  di_pp_row #(.D(4)) wr2 (.when(w), .b(b[11:8]), .a({a[15:8], ga}), .d2(f2), .d3(f3), .pp(wp2));
  di_pp_row #(.D(4)) wr3 (.when(w), .b(b[15:12]), .a({a[15:8], ga}), .d2(f2), .d3(f3), .pp(wp3));
  di_csa_row #(.LO(2), .D(2), .CI(9'b000010000)) wa0 (.when(w), .x(wx[0]), .pp(wp0),
    .c(wc[0]), .s(wx[1]), .co(wc[1]));
  di_csa_row #(.LO(3), .D(2), .CI(9'b000111000)) wa1 (.when(w), .x(wx[1]), .pp(wp1),
    .c(wc[1]), .s(wx[2]), .co(wc[2]));
  di_csa_row #(.LO(2), .D(4), .CI(9'b001110000)) wa2 (.when(w), .x(wx[2]), .pp(wp2),
    .c(wc[2]), .s(wx[3]), .co(wc[3]));
  di_csa_row #(.LO(3), .D(4), .CI(9'b011111000)) wa3 (.when(w), .x(wx[3]), .pp(wp3),
    .c(wc[3]), .s(wx[4]), .co(wc[4]));
  wire [23:0] ws;              // digits 2..7
  wire [9:0] wr;               // final ripple, wr[2*k +: 2] into digit 4+k
  assign ws[7:0] = wx[4][15:8];
  assign wr[1:0] = 2'b00;
  generate
    for (i = 0; i < 4; i = i + 1) begin : fin
      di_digit_add #(.CIN(i != 0), .COUT(i != 3), .YMAX(1)) u
        (.when(w), .x(wx[4][16+4*i +: 4]), .y({2'b00, wc[4][8+2*i +: 2]}), .ci(wr[2*i +: 2]),
         .s(ws[8+4*i +: 4]), .co(wr[2*i+2 +: 2]));
    end
  endgenerate

  // ---- outputs and completion
  assign acc_next[7:0]  = t[7:0];
  assign acc_next[15:8] = tn | ws[7:0];
  generate
    for (i = 0; i < 4; i = i + 1) begin : om
      assign acc_next[16+4*i +: 4] = {inc[4*i+2], inc[4*i+1], inc[4*i], inc[4*i+3]} | ws[8+4*i +: 4];
    end
  endgenerate
  wire [7:0] v;
  wire [4:0] h;                // h[k]: every digit from 4+k up that takes part is final
  generate
    for (i = 0; i < 8; i = i + 1) begin : va
      di_valid #(.W(4)) u (.d(acc_next[4*i +: 4]), .v(v[i]));
    end
    for (i = 0; i < 4; i = i + 1) begin : hi
      wire va;
      di_anchor ad (.d(v[4+i]), .when({wide, req[i]}), .q(va));
      if (i == 3) begin : top assign h[3] = va; end
      else begin : link
        c2 u (.a(va), .b((inc[4*i] | inc[4*i+1] | inc[4*i+2]) | h[i+1]), .q(h[i]));
      end
    end
  endgenerate
  wire low, lowq, wq, all;
  di_ctree #(.N(4)) ulo (.v(v[3:0]), .done(low));
  di_anchor awi (.d(wide), .when(w), .q(wq));
  di_anchor aac (.d(low), .when(act), .q(lowq));
  wire nq;
  di_anchor ana (.d(narrow), .when({1'b0, narrow}), .q(nq));
  wire half;
  c2 uhalf (.a(lowq), .b(nstop | h[0]), .q(half));
  c2 uall (.a(half), .b(nq | wq), .q(all));
  assign done = zero | all;
`endif
endmodule

// Producer-side encoder: plain 1-of-4 words in, tagged channel out.  done covers every input
// digit, every internal node and every output rail.  The composed acknowledge is a C-element
// of this done and the core's done.
module di_zs_encode
  (input wire [15:0] a, input wire [15:0] b,
   output wire [2:0] op, output wire [15:0] ae, output wire [15:0] be, output wire done);
`ifdef ZEROSKIP_RX
  di_zs_encode_rx checked (.a(a), .b(b), .op(op), .ae(ae), .be(be), .done(done));
`else
  wire [1:0] act = op[2:1], w = {1'b0, op[2]}, on = 2'b01;
  wire [5:0] cl;               // per operand {wide, narrow, zero}
  wire [31:0] d = {b, a};
  wire [31:0] e;
  genvar i;
  generate
    for (i = 0; i < 2; i = i + 1) begin : opd
      wire [1:0] n0, n1, n2, n3, lo, hi;   // {nonzero, zero}
      assign n0 = {|d[16*i+1  +: 3], d[16*i]};
      assign n1 = {|d[16*i+5  +: 3], d[16*i+4]};
      assign n2 = {|d[16*i+9  +: 3], d[16*i+8]};
      assign n3 = {|d[16*i+13 +: 3], d[16*i+12]};
      wire [3:0] p, q;
      wire wl, wh;
      c2 p0 (.a(n0[0]), .b(n1[0]), .q(p[0])); c2 p1 (.a(n0[0]), .b(n1[1]), .q(p[1]));
      c2 p2 (.a(n0[1]), .b(n1[0]), .q(p[2])); c2 p3 (.a(n0[1]), .b(n1[1]), .q(p[3]));
      c2 q0 (.a(n2[0]), .b(n3[0]), .q(q[0])); c2 q1 (.a(n2[0]), .b(n3[1]), .q(q[1]));
      c2 q2 (.a(n2[1]), .b(n3[0]), .q(q[2])); c2 q3 (.a(n2[1]), .b(n3[1]), .q(q[3]));
      assign lo = {|p[3:1], p[0]};
      assign hi = {|q[3:1], q[0]};
      c2 c0 (.a(hi[0]), .b(lo[0]), .q(cl[3*i]));
      c2 c1 (.a(hi[0]), .b(lo[1]), .q(cl[3*i+1]));
      c2 c2 (.a(hi[1]), .b(lo[0]), .q(wl));
      c2 c3 (.a(hi[1]), .b(lo[1]), .q(wh));
      assign cl[3*i+2] = wl | wh;
      di_code #(.W(2)) k0 (.r(n0), .when(on));
      di_code #(.W(2)) k1 (.r(n1), .when(on));
      di_code #(.W(2)) k2 (.r(n2), .when(on));
      di_code #(.W(2)) k3 (.r(n3), .when(on));
      di_code #(.W(2)) kl (.r(lo), .when(on));
      di_code #(.W(2)) kh (.r(hi), .when(on));
      di_code #(.W(3)) kc (.r(cl[3*i +: 3]), .when(on));
      di_gate #(.W(8)) gl (.d(d[16*i +: 8]), .g(op[1] | op[2]), .q(e[16*i +: 8]));
      di_gate #(.W(8)) gh (.d(d[16*i+8 +: 8]), .g(op[2]), .q(e[16*i+8 +: 8]));
    end
    for (i = 0; i < 8; i = i + 1) begin : dg
      di_code #(.W(4)) kd (.r(d[4*i +: 4]), .when(on));
      di_code #(.W(4)) ke (.r(e[4*i +: 4]), .when(i % 4 < 2 ? act : w));
    end
  endgenerate
  assign {be, ae} = e;
  wire [8:0] m;
  generate
    for (i = 0; i < 9; i = i + 1) begin : mm
      c2 u (.a(cl[i % 3]), .b(cl[3 + i / 3]), .q(m[i]));
    end
  endgenerate
  assign op = {m[5] | m[7] | m[8], m[4], m[0] | m[1] | m[2] | m[3] | m[6]};
  wire go = op[1] | op[2];
  di_code #(.W(3)) kop (.r(op), .when(on));
  di_code #(.W(1)) kgo (.r(go), .when(act));
  di_code #(.W(1)) kwi (.r(op[2]), .when(w));
  wire [7:0] v;
  generate
    for (i = 0; i < 8; i = i + 1) begin : va
      di_valid #(.W(4)) u (.d(e[4*i +: 4]), .v(v[i]));
    end
  endgenerate
  wire dl, dh, dhq, dlq, fwd, any, op0;
  di_ctree #(.N(4)) ul (.v({v[5:4], v[1:0]}), .done(dl));
  di_ctree #(.N(4)) uh (.v({v[7:6], v[3:2]}), .done(dh));
  di_anchor ah (.d(dh), .when(w), .q(dhq));
  di_anchor al (.d(dl), .when(act), .q(dlq));
  c2 uf (.a(dlq), .b(op[1] | dhq), .q(fwd));
  assign any = op[0] | fwd;
  di_anchor ad (.d(any), .when(on), .q(done));
`endif
endmodule
