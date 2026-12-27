/- Kernel evaluation of the `K = 4` row of the period table. -/
import WeightBypassPebbling.ProfileTable

namespace W1

theorem row4 : checkRow 4 5 4 7 [0, 4, 8, 9, 10, 12, 14, 16, 17] 160 = true := by decide +kernel

end W1
