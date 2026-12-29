/- Kernel evaluation of the `K = 6` row of the period table. -/
import WeightBypassPebbling.ProfileTable

namespace W1

theorem row6 : checkRow 6 5 7 5 [0, 4, 8, 8, 8, 10, 10, 11, 12, 12, 13, 14] 90 = true := by decide +kernel

end W1
