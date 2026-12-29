import InterconnectDoublePhase.StatefulCode

namespace InterconnectDoublePhase

/-- Kernel check of twin statuses `128, ..., 191`. -/
theorem status_block_2 : (List.range 64).all (fun i => statusOk (128 + i)) = true := by
  decide +kernel

end InterconnectDoublePhase
