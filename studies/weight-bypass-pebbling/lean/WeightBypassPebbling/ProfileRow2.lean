/- Kernel evaluation of the `K = 2` row of the period table. -/
import WeightBypassPebbling.ProfileTable

namespace W1

theorem row2 : checkRow 2 2 7 22 [0, 4, 8, 11, 14, 17, 20, 23, 26] 34 = true := by decide +kernel

end W1
