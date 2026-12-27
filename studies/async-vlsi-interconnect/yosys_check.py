"""Yosys flow for async_codec_ref.sv: synthesise, count gates, prove, and bind async_codec_netlist.json.

  python3 -I -B yosys_check.py [--yosys PATH] [--write]

--write regenerates async_codec_netlist.json. Without it the committed file must match byte for byte.
"""
import hashlib, json, os, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SV, NET = "async_codec_ref.sv", "async_codec_netlist.json"
FLOW = "proc; flatten; opt_clean; opt_expr; techmap; opt_expr; opt_merge; opt_clean"

def check(name, ok, detail=""):
    if not ok:
        raise RuntimeError("FAILED %s %s" % (name, detail))
    print("[YOSYS] %s%s" % (name, (" :: " + str(detail)) if detail != "" else ""))

def yosys(exe, cwd, script, expect=0):
    r = subprocess.run([exe, "-Q", "-T", "-p", script], cwd=cwd, capture_output=True, text=True)
    if (r.returncode != 0) != (expect != 0):
        raise RuntimeError("yosys exit %d: %s" % (r.returncode, (r.stdout + r.stderr)[-1500:]))
    return r.stdout + r.stderr

def compact(path, top):
    """Yosys JSON -> {cells: [[type, {pin: net}]], ports, nets}; nets keeps the RTL names for the tests."""
    with open(path) as f: m = json.load(f)["modules"][top]
    cells = [[c["type"], {p: b[0] for p, b in sorted(c["connections"].items())}] for _, c in m["cells"].items() if c["type"] != "$scopeinfo"]
    ports = {k: p["bits"] for k, p in m["ports"].items()}
    nets = {k: n["bits"] for k, n in sorted(m["netnames"].items()) if not n.get("hide_name") and k not in ports}
    return {"cells": cells, "ports": ports, "nets": nets}

# State nets are cut and become free inputs, so each property below is proved for EVERY value of the
# state and of the wires, reachable or not. `spec` is written from the code definition, not from the RTL.
CUT = "cap prev tok cpl all_done g_lane[0].u_rx.c_ab g_lane[0].u_rx.c_x g_lane[1].u_rx.c_ab g_lane[1].u_rx.c_x"
SPEC = r"""
module word(input [3:0] d, output [7:0] m);
  assign m = d == 4'hC ? 8'b00000101 : ((8'd1 << d[3:2]) | (8'd16 << d[1:0]));
endmodule
module lane_ok(input [7:0] diff, input [3:0] d, output is_word, output data_ok);
  wire [15:0] hit; wire [15:0] same;
  genvar i; generate for (i = 0; i < 16; i = i + 1) begin : g
    wire [7:0] m; word u(.d(i[3:0]), .m(m));
    assign hit[i] = diff == m; assign same[i] = d == i;
  end endgenerate
  assign is_word = |hit; assign data_ok = |(hit & same);
endmodule
module formal(input rst_n, input ready, input [15:0] w, w2, cap, prev, input tok, cpl, c0, c1, c2, c3, input ad,
              output p1, p2, p3, p4, p5, p6, p7, p8, false_claim);
  wire [7:0] data, data2; wire valid, illegal, valid2, illegal2, tok_next, tok_next2;
  dut a(.rst_n(rst_n), .ready_i(ready), .wire_i(w), .cap_i(cap), .prev_i(prev), .tok_i(tok), .cpl_i(cpl),
        .c_i({c3, c2, c1, c0}), .ad_i(ad), .data_o(data), .valid_o(valid), .illegal_o(illegal), .tok_next(tok_next));
  dut b(.rst_n(rst_n), .ready_i(ready), .wire_i(w2), .cap_i(cap), .prev_i(prev), .tok_i(tok), .cpl_i(cpl),
        .c_i({c3, c2, c1, c0}), .ad_i(ad), .data_o(data2), .valid_o(valid2), .illegal_o(illegal2), .tok_next(tok_next2));
  wire [15:0] diff = cap ^ prev; wire [1:0] is_word, data_ok;
  lane_ok l0(.diff(diff[7:0]),  .d(data[3:0]), .is_word(is_word[0]), .data_ok(data_ok[0]));
  lane_ok l1(.diff(diff[15:8]), .d(data[7:4]), .is_word(is_word[1]), .data_ok(data_ok[1]));
  wire pend = cpl & ~tok;
  // constant weight of the live toggle set, counted bit by bit
  wire [15:0] live = w ^ prev;
  wire [3:0] wt0 = live[0]+live[1]+live[2]+live[3]+live[4]+live[5]+live[6]+live[7];
  wire [3:0] wt1 = live[8]+live[9]+live[10]+live[11]+live[12]+live[13]+live[14]+live[15];
  assign p1 = ~valid | (&is_word & &data_ok & w == cap);
  assign p2 = ~valid | (wt0 == 2 & wt1 == 2);
  assign p3 = ~(valid & illegal);
  assign p4 = ~(pend & w != cap) | (~valid & illegal);
  assign p5 = data == data2;
  assign p6 = ~(tok_next & ~tok) | (valid & ready & rst_n);
  assign p7 = valid == (pend & w == cap & (&is_word));
  assign p8 = ~pend | (valid ^ illegal);
  assign false_claim = ~valid;
endmodule
"""
PROPS = (("p1", "valid_o implies every lane holds a codeword, data_o is its byte, and the live wires equal it"),
         ("p2", "constant weight: valid_o implies exactly 2 toggled wires in each lane"),
         ("p3", "valid_o and illegal_o are never high together"),
         ("p4", "between completion and acceptance, any wire difference forces valid_o=0 and illegal_o=1"),
         ("p5", "data_o does not depend on the live wires once the word is captured"),
         ("p6", "a word can only be accepted while valid_o and ready_i are both high"),
         ("p7", "no over-rejection: valid_o = complete, unaccepted, intact and legal"),
         ("p8", "a complete unaccepted word is always either valid or flagged illegal"))
# After `expose -cut`, net X splits into input X.i (used by the logic) and output X (its driver).
WRAP = r"""
module dut(input rst_n, ready_i, tok_i, cpl_i, input [15:0] wire_i, cap_i, prev_i, input [3:0] c_i, input ad_i,
           output [7:0] data_o, output valid_o, illegal_o, tok_next);
  \cutdec u (.rst_n(rst_n), .ready_i(ready_i), .wire_i(wire_i), .data_o(data_o), .valid_o(valid_o), .illegal_o(illegal_o),
    .\cap.i (cap_i), .\prev.i (prev_i), .\tok.i (tok_i), .\cpl.i (cpl_i), .\all_done.i (ad_i), .tok(tok_next),
    .\g_lane[0].u_rx.c_ab.i (c_i[0]), .\g_lane[0].u_rx.c_x.i (c_i[1]),
    .\g_lane[1].u_rx.c_ab.i (c_i[2]), .\g_lane[1].u_rx.c_x.i (c_i[3]));
endmodule
"""

def main():
    a = sys.argv[1:]; exe = None
    if "--yosys" in a: i = a.index("--yosys"); exe = os.path.abspath(a[i + 1]); del a[i:i + 2]
    exe = exe or shutil.which("yosys") or shutil.which("yowasp-yosys")
    if not exe or a not in ([], ["--write"]): raise SystemExit(__doc__)
    with open(os.path.join(HERE, SV), "rb") as f: src = f.read()
    print("ASYNC CODEC -- YOSYS SYNTHESIS AND PROOFS\nflow: " + FLOW)
    with tempfile.TemporaryDirectory(dir=os.environ.get("TMPDIR")) as t:
        with open(os.path.join(t, SV), "wb") as f: f.write(src)
        out = {"flow": "yosys: %s (LANES=2)" % FLOW, "sv_sha256": hashlib.sha256(src).hexdigest()}
        for side in ("encoder", "decoder"):
            top = "s2x8_" + side
            yosys(exe, t, "read_verilog -sv %s; hierarchy -check -top %s; %s; write_json %s.json" % (SV, top, FLOW, side))
            out[side] = compact(os.path.join(t, side + ".json"), top)
            n = {}
            for c, _ in out[side]["cells"]: n[c] = n.get(c, 0) + 1
            check("%s synthesised, LANES=2" % side, True, "%d cells %s" % (sum(n.values()), dict(sorted(n.items()))))
        for lanes in (1, 4):
            for side in ("encoder", "decoder"):
                yosys(exe, t, "read_verilog -sv %s; hierarchy -check -top s2x8_%s -chparam LANES %d; synth -run coarse:; stat" % (SV, side, lanes))
        check("full synth also succeeds for LANES = 1 and 4", True)
        blob = json.dumps(out, sort_keys=True, separators=(",", ":")).encode() + b"\n"
        if a:
            with open(os.path.join(HERE, NET), "wb") as f: f.write(blob)
        with open(os.path.join(HERE, NET), "rb") as f: check("committed netlist = fresh synthesis, byte for byte", f.read() == blob, hashlib.sha256(blob).hexdigest())
        # proofs, once on the RTL as read and once on the mapped gates
        with open(os.path.join(t, "spec.v"), "w") as f: f.write(SPEC + WRAP)
        cut = "select -set s %s; expose -cut @s; delete */t:$_DFF_* */t:$_DLATCH_* */t:$dlatch */t:$adlatch */t:$dff */t:$adff; opt_clean; scc -expect 0" % " ".join("w:" + x.replace("[", "\\[").replace("]", "\\]") for x in CUT.split())
        for kind, flow in (("RTL", "proc; flatten; opt_clean"), ("gates", FLOW)):
            yosys(exe, t, "read_verilog -sv %s; hierarchy -check -top s2x8_decoder; %s; %s; rename -top cutdec; write_rtlil cut_%s.il" % (SV, flow, cut, kind))
            prep = "read_rtlil cut_%s.il; read_verilog spec.v; hierarchy -check -top formal; proc; flatten; opt" % kind
            r = yosys(exe, t, prep + "".join("; sat -verify -prove %s 1" % p for p, _ in PROPS))
            check("%s: %d SAT proofs over all state and wire values" % (kind, len(PROPS)), r.count("no model found: SUCCESS!") == len(PROPS))
            r = yosys(exe, t, prep + "; sat -verify -prove false_claim 1", expect=1)
            check("%s: control, the false claim 'valid_o is never high' is refuted" % kind, "model found: FAIL!" in r)
        for p, s in PROPS: print("        %s  %s" % (p, s))
        r = yosys(exe, t, "read_rtlil cut_RTL.il; rename cutdec gold; read_rtlil cut_gates.il; rename cutdec gate; miter -equiv -flatten -make_outputs gold gate m; hierarchy -top m; sat -verify -prove trigger 0 m")
        check("RTL and mapped gates are equivalent with the state cut", "no model found: SUCCESS!" in r)
    print("\nALL YOSYS CHECKS PASSED")

if __name__ == "__main__":
    main()
