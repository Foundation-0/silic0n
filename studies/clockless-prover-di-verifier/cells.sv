// Structural cells. Yosys keeps them as black boxes so that no optimiser touches hazard-critical logic.
// Every other gate in the design comes from the shared abc mapping of tile_datapath.sv.
`ifdef SYNTHESIS
(* blackbox *) module c2     (input wire a, input wire b, output wire q); endmodule
(* blackbox *) module g_xor  (input wire a, input wire b, output wire y); endmodule
(* blackbox *) module g_and  (input wire a, input wire b, output wire y); endmodule
(* blackbox *) module g_or   (input wire a, input wire b, output wire y); endmodule
(* blackbox *) module g_nor  (input wire a, input wire b, output wire y); endmodule
(* blackbox *) module g_nor3 (input wire a, input wire b, input wire c, output wire y); endmodule
(* blackbox *) module g_nor4 (input wire a, input wire b, input wire c, input wire d, output wire y); endmodule
(* blackbox *) module g_inv  (input wire a, output wire y); endmodule
(* blackbox *) module g_buf  (input wire a, output wire y); endmodule
(* blackbox *) module saff   (input wire d, input wire go, output wire t, output wire f); endmodule
`else
module c2 (input wire a, input wire b, output reg q);
  initial q = 1'b0;
  always @* if (a == b) q = a;
endmodule
module g_xor  (input wire a, input wire b, output wire y); assign y = a ^ b; endmodule
module g_and  (input wire a, input wire b, output wire y); assign y = a & b; endmodule
module g_or   (input wire a, input wire b, output wire y); assign y = a | b; endmodule
module g_nor  (input wire a, input wire b, output wire y); assign y = ~(a | b); endmodule
module g_nor3 (input wire a, input wire b, input wire c, output wire y); assign y = ~(a | b | c); endmodule
module g_nor4 (input wire a, input wire b, input wire c, input wire d, output wire y); assign y = ~(a | b | c | d); endmodule
module g_inv  (input wire a, output wire y); assign y = ~a; endmodule
module g_buf  (input wire a, output wire y); assign y = a; endmodule
// Sense-amplifier flip-flop. Both rails are low while go is low. A rising go resolves exactly one
// rail from d, and that decision then ignores d until go falls.
module saff (input wire d, input wire go, output reg t, output reg f);
  initial {t, f} = 2'b00;
  always @(posedge go) begin t <= d; f <= ~d; end
  always @(negedge go) begin t <= 1'b0; f <= 1'b0; end
endmodule
`endif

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
