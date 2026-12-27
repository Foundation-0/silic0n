import InterconnectDoublePhase.StatefulCode

namespace InterconnectDoublePhase

/-- Kernel check of twin statuses `256, ..., 319`. -/
theorem status_block_4 : (List.range 64).all (fun i => statusOk (256 + i)) = true := by
  decide +kernel

end InterconnectDoublePhase
