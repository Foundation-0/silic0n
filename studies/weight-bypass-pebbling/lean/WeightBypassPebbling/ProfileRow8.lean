/- Kernel evaluation of the `K = 8` row of the period table. -/
import WeightBypassPebbling.ProfileTable

namespace W1

theorem row8 : checkRow 8 2 1 0 [0, 4, 8] 4 = true := by decide +kernel

end W1
