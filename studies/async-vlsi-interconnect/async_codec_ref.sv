// async_codec_ref.sv -- S2x8: crosstalk-aware, delay-insensitive, 2-phase wire codec.
//
// Code: each 4-bit nibble toggles exactly 2 of 8 wires, and never 2 ADJACENT wires.
//   hi = d[3:2] selects one of wires 0..3, lo = d[1:0] selects one of wires 4..7.
//   The single adjacent pair {3,4} (d = 4'hC) is remapped to the spare pair {0,2}.
//   => alphabet is an antichain (delay-insensitive) and independent in the path graph
//      (worst Miller factor 1 + 2*lambda with no shield inside the lane).
//   Place one grounded shield between lanes.
//
// Timing contract: the inter-chip/inter-block wires wire_o -> wire_i and the ack wire may
// have ANY finite delay. Inside each module, gates are assumed faster than a handshake
// round trip (local relative-timing constraint; see THEOREMS.md, "RTL").
// Map c_element to a library C-element (or hard macro). Do NOT let synthesis restructure
// it and do NOT infer it as a transparent latch: that form glitches (see the NEGCTL).

module c_element (
  input  logic rst_n,
  input  logic a,
  input  logic b,
  output logic y
);
  (* keep *) logic q;
  assign q = rst_n & ((a & b) | (q & (a | b)));
  assign y = q;
endmodule

// Balanced heap-indexed C-element tree: output rises after ALL inputs rise and
// falls after ALL inputs fall.
module c_tree #(parameter int N = 2) (
  input  logic         rst_n,
  input  logic [N-1:0] in,
  output logic         out
);
  logic [2*N-2:0] node;
  assign node[2*N-2:N-1] = in;
  for (genvar i = 0; i < N-1; i++) begin : g_node
    c_element u_c (.rst_n(rst_n), .a(node[2*i+1]), .b(node[2*i+2]), .y(node[i]));
  end
  assign out = node[0];
endmodule

module s2x8_mask (
  input  logic [3:0] d,
  output logic [7:0] m
);
  logic x;
  assign x    = d[3] & d[2] & ~d[1] & ~d[0];       // 4'hC: would be adjacent pair {3,4}
  assign m[0] = (~d[3] & ~d[2]) | x;
  assign m[1] = ~d[3] &  d[2];
  assign m[2] = ( d[3] & ~d[2]) | x;
  assign m[3] =  d[3] &  d[2] & ~x;
  assign m[4] = ~d[1] & ~d[0] & ~x;
  assign m[5] = ~d[1] &  d[0];
  assign m[6] =  d[1] & ~d[0];
  assign m[7] =  d[1] &  d[0];
endmodule

module s2x8_lane_rx (
  input  logic       rst_n,
  input  logic [7:0] diff,
  output logic [3:0] d,
  output logic       done,
  output logic       illegal
);
  logic x, any_a, any_b, c_ab, c_x, two_a, two_b;
  assign x     = diff[0] & diff[2];
  assign any_a = |diff[3:0];
  assign any_b = |diff[7:4];
  assign d[3]  = diff[2] | diff[3];
  assign d[2]  = diff[1] | diff[3] | x;
  assign d[1]  = diff[6] | diff[7];
  assign d[0]  = diff[5] | diff[7];
  c_element u_ab (.rst_n(rst_n), .a(any_a),   .b(any_b),   .y(c_ab));
  c_element u_x  (.rst_n(rst_n), .a(diff[0]), .b(diff[2]), .y(c_x));
  assign done  = c_ab | c_x;
  // Flags every received set of weight >= 2 that is not a codeword.
  assign two_a = (diff[1] & (diff[0] | diff[2] | diff[3])) | (diff[3] & (diff[0] | diff[2]));
  assign two_b = (diff[4] & (diff[5] | diff[6] | diff[7])) | (diff[5] & (diff[6] | diff[7]))
               | (diff[6] & diff[7]);
  assign illegal = two_a | two_b | (diff[3] & diff[4]) | (x & any_b);
endmodule

// Sender. Local side: 4-phase bundled (req_i/src_ack_o). Link side: 2-phase DI.
module s2x8_encoder #(parameter int LANES = 2) (
  input  logic               rst_n,
  input  logic [4*LANES-1:0] data_i,
  input  logic               req_i,
  output logic               src_ack_o,
  output logic [8*LANES-1:0] wire_o,
  input  logic               link_ack_i
);
  logic [8*LANES-1:0] mask;
  logic phase, idle;
  (* keep *) logic fire;
  for (genvar k = 0; k < LANES; k++) begin : g_lane
    s2x8_mask u_m (.d(data_i[4*k +: 4]), .m(mask[8*k +: 8]));
  end
  assign idle = ~(phase ^ link_ack_i);
  assign fire = rst_n & req_i & (idle | fire);      // generalized C: set req&idle, reset ~req
  always_ff @(posedge fire or negedge rst_n)
    if (!rst_n) begin
      wire_o <= '0;
      phase  <= 1'b0;
    end else begin
      wire_o <= wire_o ^ mask;
      phase  <= ~phase;
    end
  assign src_ack_o = fire;
endmodule

// Receiver. Link side: 2-phase DI. Local side: 4-phase bundled (valid_o/ready_i).
module s2x8_decoder #(parameter int LANES = 2) (
  input  logic               rst_n,
  input  logic [8*LANES-1:0] wire_i,
  output logic               link_ack_o,
  output logic [4*LANES-1:0] data_o,
  output logic               valid_o,
  input  logic               ready_i,
  output logic               illegal_o
);
  logic [8*LANES-1:0] prev, diff;
  logic [LANES-1:0]   done, bad;
  logic tok, en;
  assign diff = wire_i ^ prev;
  for (genvar k = 0; k < LANES; k++) begin : g_lane
    s2x8_lane_rx u_rx (.rst_n(rst_n), .diff(diff[8*k +: 8]), .d(data_o[4*k +: 4]),
                       .done(done[k]), .illegal(bad[k]));
  end
  c_tree #(.N(LANES)) u_tree (.rst_n(rst_n), .in(done), .out(valid_o));
  c_element u_tok (.rst_n(rst_n), .a(valid_o), .b(ready_i), .y(tok));
  assign en = tok & valid_o;
  always_latch
    if (!rst_n)  prev = '0;
    else if (en) prev = wire_i;
  always_ff @(negedge tok or negedge rst_n)
    if (!rst_n) link_ack_o <= 1'b0;
    else        link_ack_o <= ~link_ack_o;
  assign illegal_o = |bad;
endmodule
