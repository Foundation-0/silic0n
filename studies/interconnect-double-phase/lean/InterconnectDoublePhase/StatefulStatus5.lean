import InterconnectDoublePhase.StatefulCode

namespace InterconnectDoublePhase

/-- Kernel check of twin statuses `320, ..., 383`. -/
theorem status_block_5 : (List.range 64).all (fun i => statusOk (320 + i)) = true := by
  decide +kernel

end InterconnectDoublePhase
