import InterconnectDoublePhase.StatefulCode

namespace InterconnectDoublePhase

/-- Kernel check of twin statuses `384, ..., 447`. -/
theorem status_block_6 : (List.range 64).all (fun i => statusOk (384 + i)) = true := by
  decide +kernel

end InterconnectDoublePhase
