import InterconnectDoublePhase.StatefulCode

namespace InterconnectDoublePhase

/-- Kernel check of twin statuses `0, ..., 63`. -/
theorem status_block_0 : (List.range 64).all (fun i => statusOk (0 + i)) = true := by
  decide +kernel

end InterconnectDoublePhase
