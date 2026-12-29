import InterconnectDoublePhase.StatefulCode

namespace InterconnectDoublePhase

/-- Kernel check of twin statuses `192, ..., 255`. -/
theorem status_block_3 : (List.range 64).all (fun i => statusOk (192 + i)) = true := by
  decide +kernel

end InterconnectDoublePhase
