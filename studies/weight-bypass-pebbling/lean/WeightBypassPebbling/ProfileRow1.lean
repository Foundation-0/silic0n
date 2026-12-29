/- Kernel evaluation of the `K = 1` row of the period table. -/
import WeightBypassPebbling.ProfileTable

namespace W1

theorem row1 : checkRow 1 1 1 4 [0, 4] 5 = true := by decide +kernel

end W1
