// AsyncCore-DI: clockless 8x8 multiply-accumulate, acc_next = (acc + a*b) mod 2^16.
// Requires di_cca.sv (C-elements, completion trees, digit adder).
//
// di_mac8       combinational-style (C-element) datapath with completion output
// di_mac8_stage the same datapath closed into a self-timed accumulator ring

// Dual-rail OR of two "digit is nonzero" flags, input-complete. {nonzero, zero}
module di_nz2 (input wire [1:0] p, input wire [1:0] q, output wire [1:0] r);
  wire [3:0] m;
  c2 u0 (.a(p[0]), .b(q[0]), .q(m[0]));
  c2 u1 (.a(p[0]), .b(q[1]), .q(m[1]));
  c2 u2 (.a(p[1]), .b(q[0]), .q(m[2]));
  c2 u3 (.a(p[1]), .b(q[1]), .q(m[3]));
  assign r = {m[1] | m[2] | m[3], m[0]};
endmodule

module di_nz_operand (input wire [15:0] d, output wire [1:0] nz);
  wire [1:0] lo, hi;
  di_nz2 u0 (.p({|d[3:1],  d[0]}), .q({|d[7:5],   d[4]}),  .r(lo));
  di_nz2 u1 (.p({|d[11:9], d[8]}), .q({|d[15:13], d[12]}), .r(hi));
  di_nz2 u2 (.p(lo), .q(hi), .r(nz));
endmodule

// Pass each rail of d only when the one-hot control g fires.
module di_gate #(parameter W = 16) (input wire [W-1:0] d, input wire g, output wire [W-1:0] q);
  genvar i;
  generate
    for (i = 0; i < W; i = i + 1) begin : r
      c2 u (.a(d[i]), .b(g), .q(q[i]));
    end
  endgenerate
endmodule

// Shared multiples of the multiplicand: d2 = 2a and d3 = 3a, five digits each.
module di_multiples (input wire [15:0] a, output wire [19:0] d2, output wire [19:0] d3);
  wire [3:0] lo0, lo1, hi0, hi1;
  wire [14:0] k;               // 1-of-3 carries of the 3a chain, k[3*i +: 3] into digit i
  assign k[2:0] = 3'b000;
  genvar i;
  generate
    for (i = 0; i < 4; i = i + 1) begin : bits
      assign lo0[i] = a[4*i]   | a[4*i+2];
      assign lo1[i] = a[4*i+1] | a[4*i+3];
      assign hi0[i] = a[4*i]   | a[4*i+1];
      assign hi1[i] = a[4*i+2] | a[4*i+3];
    end
    for (i = 1; i < 4; i = i + 1) begin : dig
      // 2a: low bit of digit i, high bit of digit i-1
      c2 u0 (.a(lo0[i]), .b(hi0[i-1]), .q(d2[4*i]));
      c2 u1 (.a(lo0[i]), .b(hi1[i-1]), .q(d2[4*i+1]));
      c2 u2 (.a(lo1[i]), .b(hi0[i-1]), .q(d2[4*i+2]));
      c2 u3 (.a(lo1[i]), .b(hi1[i-1]), .q(d2[4*i+3]));
      // 3a: 3*digit + carry, carry in {0,1,2}; digit 0 and digit 3 decide the carry early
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
  endgenerate
  assign d2[3:0]   = {1'b0, lo1[0], 1'b0, lo0[0]};
  assign d2[19:16] = {2'b00, hi1[3], hi0[3]};
  assign d3[3:0]   = {a[1], a[2], a[3], a[0]};
  assign k[5:3]    = {a[3], a[2], a[0] | a[1]};
  assign d3[19:16] = {1'b0, k[14:12]};
endmodule

// One partial-product row: b_digit * a, selected from {0, a, 2a, 3a}.
module di_pp_row (input wire [3:0] b, input wire [15:0] a, input wire [19:0] d2,
                  input wire [19:0] d3, output wire [19:0] pp);
  localparam [19:0] HAS1 = 20'h0FFFF;   // rails that can ever be high
  localparam [19:0] HAS2 = 20'h3FFF5;
  localparam [19:0] HAS3 = 20'h7FFFF;
  wire [19:0] d1 = {4'b0000, a};
  genvar i;
  generate
    for (i = 0; i < 20; i = i + 1) begin : r
      wire q1, q2, q3, z;
      if (HAS1[i]) begin : g1 c2 u (.a(d1[i]), .b(b[1]), .q(q1)); end
      else begin : n1 assign q1 = 1'b0; end
      if (HAS2[i]) begin : g2 c2 u (.a(d2[i]), .b(b[2]), .q(q2)); end
      else begin : n2 assign q2 = 1'b0; end
      if (HAS3[i]) begin : g3 c2 u (.a(d3[i]), .b(b[3]), .q(q3)); end
      else begin : n3 assign q3 = 1'b0; end
      // digit value 0: forced early by b=0, and in the top digit also by b=1
      if (i == 16)          begin : z4 assign z = b[0] | b[1]; end
      else if (i % 4 == 0)  begin : z0 assign z = b[0]; end
      else                  begin : zn assign z = 1'b0; end
      assign pp[i] = (z | q1) | (q2 | q3);
    end
  endgenerate
endmodule

module di_mac8 (input wire [15:0] a, input wire [15:0] b, input wire [31:0] acc,
                output wire [31:0] acc_next, output wire done);
`ifdef ASYNCCORE_RX
  // Route the returns from the receiving pins through the mapped completion tree.
  di_mac8_rx checked (.a(a), .b(b), .acc(acc), .acc_next(acc_next), .done(done));
`else
  // Zero skip: when a==0 or b==0 the multiplier never leaves NULL and acc is steered past it.
  wire [1:0] nza, nzb;
  di_nz_operand uza (.d(a), .nz(nza));
  di_nz_operand uzb (.d(b), .nz(nzb));
  wire go, s0, s1, s2;
  c2 ugo (.a(nza[1]), .b(nzb[1]), .q(go));
  c2 us0 (.a(nza[0]), .b(nzb[0]), .q(s0));
  c2 us1 (.a(nza[0]), .b(nzb[1]), .q(s1));
  c2 us2 (.a(nza[1]), .b(nzb[0]), .q(s2));
  wire skip = s0 | s1 | s2;

  wire [15:0] ga, gb;
  wire [31:0] gacc, bypass;
  di_gate #(.W(16)) uga (.d(a), .g(go), .q(ga));
  di_gate #(.W(16)) ugb (.d(b), .g(go), .q(gb));
  di_gate #(.W(32)) ugc (.d(acc), .g(go), .q(gacc));
  di_gate #(.W(32)) uby (.d(acc), .g(skip), .q(bypass));

  wire [19:0] d2, d3;
  di_multiples um (.a(ga), .d2(d2), .d3(d3));

  // Carry-save rows: row j adds b_j * a at digits j..j+4.
  wire [31:0] x [0:4];
  wire [17:0] c [0:4];         // c[j][2*i +: 2] is the dual-rail carry into digit i
  assign x[0] = gacc;
  assign c[0] = 18'b0;
  genvar i, j;
  generate
    for (j = 0; j < 4; j = j + 1) begin : row
      wire [19:0] pp;
      di_pp_row upp (.b(gb[4*j +: 4]), .a(ga), .d2(d2), .d3(d3), .pp(pp));
      for (i = 0; i < 9; i = i + 1) begin : dig
        if (i >= j && i <= j + 4) begin : add
          di_digit_add #(.CIN(j != 0), .COUT(i != 7), .YMAX(i == j + 4 ? 2 : 3)) u
            (.x(x[j][4*i +: 4]), .y(pp[4*(i-j) +: 4]), .ci(c[j][2*i +: 2]),
             .s(x[j+1][4*i +: 4]), .co(c[j+1][2*i+3 -: 2]));
        end else if (i < 8) begin : pass
          assign x[j+1][4*i +: 4] = x[j][4*i +: 4];
        end
      end
    end
  endgenerate

  // Carry-completion row: absorbs the saved carries of digits 4..7 with early carry.
  wire [31:0] sum;
  wire [17:0] rc;
  assign sum[15:0] = x[4][15:0];
  assign rc[9:8] = 2'b00;
  generate
    for (i = 4; i < 8; i = i + 1) begin : fin
      di_digit_add #(.CIN(i != 4), .COUT(i != 7), .YMAX(1)) u
        (.x(x[4][4*i +: 4]), .y({2'b00, c[4][2*i +: 2]}), .ci(rc[2*i +: 2]),
         .s(sum[4*i +: 4]), .co(rc[2*i+2 +: 2]));
    end
  endgenerate
  assign acc_next = sum | bypass;

  // Completion covers the outputs and, when the multiplier ran, every digit of 2a and 3a
  // (rows select only one multiple, so the unselected ones need explicit acknowledgement).
  wire out_done, mult_done;
  di_cd4 #(.D(8))  ucd_out  (.d(acc_next), .done(out_done));
  di_cd4 #(.D(10)) ucd_mult (.d({d3, d2}), .done(mult_done));
  c2 udone (.a(out_done), .b(mult_done | skip), .q(done));
`endif
endmodule

// Half-buffer register: every rail is a C-element enabled by en.
module di_reg #(parameter W = 32, parameter [W-1:0] INIT = 0)
  (input wire rst_n, input wire en, input wire [W-1:0] d, output wire [W-1:0] q);
  genvar i;
  generate
    for (i = 0; i < W; i = i + 1) begin : r
      if (INIT[i]) begin : one  c2s u (.a(d[i]), .b(en), .rst_n(rst_n), .q(q[i])); end
      else         begin : zero c2r u (.a(d[i]), .b(en), .rst_n(rst_n), .q(q[i])); end
    end
  endgenerate
endmodule

// Self-timed accumulator: input register, datapath, and a three-register ring that holds
// one DATA token (the accumulator, reset to zero), one NULL spacer and one bubble.
module di_mac8_stage
  (input wire rst_n,
   input wire [15:0] a, input wire [15:0] b, output wire in_ack,
   output wire [31:0] acc, output wire acc_valid, input wire acc_ack);
  wire [31:0] ab, nxt, r1, r2, r3;
  wire core_done, v1, v2, v3, used, took;

  di_reg #(.W(32)) uin (.rst_n(rst_n), .en(~used), .d({b, a}), .q(ab));
  di_cd4 #(.D(8)) ucdin (.d(ab), .done(in_ack));

  di_mac8 core (.a(ab[15:0]), .b(ab[31:16]), .acc(r3), .acc_next(nxt), .done(core_done));

  di_reg #(.W(32)) u1 (.rst_n(rst_n), .en(~v2), .d(nxt), .q(r1));
  di_cd4 #(.D(8)) ucd1 (.d(r1), .done(v1));
  c2r uused (.a(v1), .b(core_done), .rst_n(rst_n), .q(used));

  di_reg #(.W(32)) u2 (.rst_n(rst_n), .en(~took), .d(r1), .q(r2));
  di_cd4 #(.D(8)) ucd2 (.d(r2), .done(v2));
  assign acc = r2;
  assign acc_valid = v2;

  di_reg #(.W(32), .INIT(32'h11111111)) u3 (.rst_n(rst_n), .en(~used), .d(r2), .q(r3));
  di_cd4 #(.D(8)) ucd3 (.d(r3), .done(v3));
  c2s utook (.a(v3), .b(acc_ack), .rst_n(rst_n), .q(took));
endmodule
