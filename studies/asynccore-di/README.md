# AsyncCore-DI

This package contains clockless carry-completion adders, an unsigned 8 by 8 multiply-accumulate core and a synchronous reference. The MAC computes the low 16 bits of `acc + a * b`. Digits use one of four rails and carries use two rails.

**Use the receiver-protected mapping for independent wire delays.** In the local design, an inactive input can retain an old value after reset completion. [The audit](AUDIT_R1_ASYNCCORE.md) gives a two-addition example and the exact failing delay. The repair waits for receipts from the receiving pins. It adds substantial switching activity.

[Findings](FINDINGS.md) summarizes the measured tradeoff.

## Reproduce

Run in this directory with Python 3.14 and Yosys 0.72. The Python programs use only the standard library. The Yosys command can be a native executable or YoWASP. If Yosys is not on `PATH`, set `ASYNCCORE_YOSYS` to the absolute executable path.

```sh
export CUDA_VISIBLE_DEVICES="" PYTHONDONTWRITEBYTECODE=1
sha256sum -c SHA256SUMS
python3 -I -B -W error yosys_verify_asynccore.py
python3 -I -B -W error verify_receivers.py
python3 -I -B check_asynccore_independent.py > ../run1.json
python3 -I -O -B check_asynccore_independent.py > ../run2.json
python3 -I -B -W error check_asynccore_independent.py > ../run3.json
cmp summary.json ../run1.json
cmp ../run1.json ../run2.json
cmp ../run1.json ../run3.json
sha256sum ../run1.json ../run2.json ../run3.json
sha256sum -c SHA256SUMS
```

The first Python command resynthesizes the designs and controls, replaces the generated files under `netlists` and runs the SAT battery. Allow several minutes. The second reads each protected SystemVerilog graph back through Yosys, compares its gates and terminal connections and proves the delayed-pin step. The simulator can run on the supplied JSON without Yosys.

Use the recorded tool build for exact regeneration. Different ABC mappings may change the graph, proof obligations and hashes.

## Integration

Define `ASYNCCORE_RX` and read the generated receiver files with the source RTL. For example, the following checks the protected MAC hierarchy with the configured Yosys build.

```sh
${ASYNCCORE_YOSYS:-yowasp-yosys} -q -p 'read_verilog -sv -DASYNCCORE_RX di_cca.sv di_mac8.sv netlists/*_rx.sv; hierarchy -check -top di_mac8; proc; check -assert di_mac8'
```

Without the define, the source describes the local logic used as input to technology mapping. The flow runs process lowering, flattening with preserved validity and C boundaries, optimization, techmap and ABC. It then opens validity boundaries and adds the receipt circuits structurally. Preserve the atomic C and shared sensing pin in `di_rx`.

Reoptimizing the output can bypass acknowledgment. Recheck any new mapping.

Apply one valid rail per digit from a settled spacer. Hold inputs until done rises and hold spacer until done falls. The protected core proof ends at the monitored output nodes. [Theorems](THEOREMS.md) explains the cell assumptions, the separate status of the feedback stage and why transition counts cannot establish silicon power.

## Evidence

* `formal.txt` contains the synthesis census, proof ledger and negative controls. `receivers.txt` records readback and wire proofs.

* `netlists/di_cca8.json`, `di_cca16.json` and `di_mac8.json` are the protected normalized graphs. Each includes ports, scalar gate connections and selected named nets. The receiver's internal pin is represented by a buffer. The original C reader precedes the buffer block in numeric cell order. The other reader launches the return route.

* The `*_local.json` graphs retain the original fork assumption. The local ring, two synchronous baselines, scaling adders and twenty synthesized controls are also included. `*_rx.sv` files are generated structural RTL.

* `summary.json` contains exact histograms, delay statistics, control outcomes and switching totals. `reproduction.txt` records the executable versions, exit codes and output digests. The manifest covers all other files.
