import InterconnectDoublePhase.StatefulCode

namespace InterconnectDoublePhase

/-- Kernel check of twin statuses `64, ..., 127`. -/
theorem status_block_1 : (List.range 64).all (fun i => statusOk (64 + i)) = true := by
  decide +kernel

end InterconnectDoublePhase
