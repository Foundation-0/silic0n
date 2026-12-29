// Define ASYNCCORE_RX and read the generated *_rx.sv files to use receiver
// completion. The unguarded local logic is the input to the mapping pass.
// AsyncCore-DI: clockless 1-of-4 / dual-rail carry-completion adders.
//
// Encoding.  A radix-4 digit is a 1-of-4 code (rail v high means value v).
// A carry is dual-rail ({one, zero}).  All rails low is the NULL spacer.
// Protocol.  4-phase return-to-zero: NULL -> DATA -> (done=1) -> NULL -> (done=0).
// No clock appears anywhere.  The only storage element is the Muller C-element.

// Muller C-element: output rises when both inputs are 1, falls when both are 0.
`ifdef SYNTHESIS
(* blackbox *) module c2(input wire a, input wire b, output wire q); endmodule
`else
(* keep_hierarchy *)
module c2 (input wire a, input wire b, output wire q);
  assign q = (a & b) | (q & (a | b));
endmodule
`endif

// C-element with active-low asynchronous reset to 0.
(* keep_hierarchy *)
module c2r (input wire a, input wire b, input wire rst_n, output wire q);
  assign q = rst_n & ((a & b) | (q & (a | b)));
endmodule

// C-element with active-low asynchronous set to 1.
(* keep_hierarchy *)
module c2s (input wire a, input wire b, input wire rst_n, output wire q);
  assign q = ~rst_n | ((a & b) | (q & (a | b)));
endmodule

// Validity (OR) of one 1-of-n code group.  The hierarchy boundary is load-bearing: without
// it, logic optimization rebuilds the OR from internal nodes that bypass the output rail
// itself, and done can then rise before that rail has.  The flow dissolves the boundary
// only after technology mapping.
(* keep_hierarchy, di_boundary *)
module di_valid #(parameter W = 4) (input wire [W-1:0] d, output wire v);
  assign v = |d;
endmodule

// Joint completion of N validity signals: a tree of N-1 C-elements (heap order).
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

// Completion detector for D radix-4 digits.
module di_cd4 #(parameter D = 4) (input wire [4*D-1:0] d, output wire done);
  wire [D-1:0] v;
  genvar i;
  generate
    for (i = 0; i < D; i = i + 1) begin : dig
      di_valid #(.W(4)) u (.d(d[4*i +: 4]), .v(v[i]));
    end
  endgenerate
  di_ctree #(.N(D)) tree (.v(v), .done(done));
endmodule

// Radix-4 digit adder: x + y + ci = s + 4*co.
// YMAX bounds the largest value y can take, so impossible minterms are not built.
// The carry is early: x+y<=2 kills, x+y>=4 generates, both without waiting for ci.
// Only x+y==3 waits for ci.  The sum digit always waits for x, y and ci, so it
// acknowledges every input even when the carry output has already departed.
module di_digit_add #(parameter CIN = 1, parameter COUT = 1, parameter YMAX = 3)
  (input wire [3:0] x, input wire [3:0] y, input wire [1:0] ci,
   output wire [3:0] s, output wire [1:0] co);
  wire [15:0] m;
  genvar i, j;
  generate
    for (i = 0; i < 4; i = i + 1) begin : mx
      for (j = 0; j < 4; j = j + 1) begin : my
        if (j <= YMAX) begin : on
          c2 u (.a(x[i]), .b(y[j]), .q(m[4*i+j]));
        end else begin : off
          assign m[4*i+j] = 1'b0;
        end
      end
    end
  endgenerate
  // t[v] is high exactly when x + y == v
  wire [6:0] t;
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
  generate
    if (CIN) begin : with_cin
      wire [3:0] h0, h1;
      genvar v;
      for (v = 0; v < 4; v = v + 1) begin : sd
        c2 u0 (.a(r[v]), .b(ci[0]), .q(h0[v]));
        c2 u1 (.a(r[v]), .b(ci[1]), .q(h1[v]));
      end
      assign s = h0 | {h1[2:0], h1[3]};
      assign co = COUT ? {gen | h1[3], kill | h0[3]} : 2'b00;
    end else begin : no_cin
      assign s = r;
      assign co = COUT ? {gen, kill | t[3]} : 2'b00;
    end
  endgenerate
endmodule

// D-digit (2*D-bit) carry-completion adder with joint completion of sum and carry.
module di_cca #(parameter D = 4)
  (input wire [4*D-1:0] a, input wire [4*D-1:0] b,
   output wire [4*D-1:0] s, output wire [1:0] cout, output wire done);
  wire [2*D+1:0] c;
  assign c[1:0] = 2'b00;
  wire [D:0] v;
  genvar i;
  generate
    for (i = 0; i < D; i = i + 1) begin : dig
      di_digit_add #(.CIN(i != 0)) add
        (.x(a[4*i +: 4]), .y(b[4*i +: 4]), .ci(c[2*i +: 2]),
         .s(s[4*i +: 4]), .co(c[2*i+2 +: 2]));
      di_valid #(.W(4)) val (.d(s[4*i +: 4]), .v(v[i]));
    end
  endgenerate
  assign cout = c[2*D +: 2];
  di_valid #(.W(2)) valc (.d(cout), .v(v[D]));
  di_ctree #(.N(D+1)) tree (.v(v), .done(done));
endmodule

module di_cca8 (input wire [15:0] a, input wire [15:0] b,
                output wire [15:0] s, output wire [1:0] cout, output wire done);
`ifdef ASYNCCORE_RX
  di_cca8_rx checked (.a(a), .b(b), .s(s), .cout(cout), .done(done));
`else
  di_cca #(.D(4)) u (.a(a), .b(b), .s(s), .cout(cout), .done(done));
`endif
endmodule

module di_cca16 (input wire [31:0] a, input wire [31:0] b,
                 output wire [31:0] s, output wire [1:0] cout, output wire done);
`ifdef ASYNCCORE_RX
  di_cca16_rx checked (.a(a), .b(b), .s(s), .cout(cout), .done(done));
`else
  di_cca #(.D(8)) u (.a(a), .b(b), .s(s), .cout(cout), .done(done));
`endif
endmodule

// Wider instances exist only to measure how completion latency scales with N.
module di_cca32 (input wire [63:0] a, input wire [63:0] b,
                 output wire [63:0] s, output wire [1:0] cout, output wire done);
`ifdef ASYNCCORE_RX
  di_cca32_rx checked (.a(a), .b(b), .s(s), .cout(cout), .done(done));
`else
  di_cca #(.D(16)) u (.a(a), .b(b), .s(s), .cout(cout), .done(done));
`endif
endmodule

module di_cca64 (input wire [127:0] a, input wire [127:0] b,
                 output wire [127:0] s, output wire [1:0] cout, output wire done);
`ifdef ASYNCCORE_RX
  di_cca64_rx checked (.a(a), .b(b), .s(s), .cout(cout), .done(done));
`else
  di_cca #(.D(32)) u (.a(a), .b(b), .s(s), .cout(cout), .done(done));
`endif
endmodule

// Protected mapping primitive. Keep the taps inside the receiving cell.
// The buffered input node is both the local C pin and the receipt driver.
// The physical implementation must preserve this atomic pin contract.
(* keep_hierarchy *)
module di_rx #(parameter TAP_A=1, parameter TAP_B=1)
  (input wire a, b, output wire q, ra, rb);
  wire ia, ib;
  generate
    if (TAP_A) begin : la
      assign ia = a;
      receipt_buf tap_a (.a(a), .y(ra));
    end else begin : da
      assign ia = a;
      assign ra = 1'b0;
    end
    if (TAP_B) begin : lb
      assign ib = b;
      receipt_buf tap_b (.a(b), .y(rb));
    end else begin : db
      assign ib = b;
      assign rb = 1'b0;
    end
  endgenerate
  c2 decision (.a(ia), .b(ib), .q(q));
endmodule

`ifdef SYNTHESIS
(* blackbox *) module receipt_buf(input wire a, output wire y); endmodule
`else
module receipt_buf(input wire a, output wire y);
  assign y = a;
endmodule
`endif
