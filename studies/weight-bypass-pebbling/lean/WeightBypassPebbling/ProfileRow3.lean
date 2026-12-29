/- Kernel evaluation of the `K = 3` row of the period table. -/
import WeightBypassPebbling.ProfileTable

namespace W1

theorem row3 : checkRow 3 6 5 12 [0, 4, 8, 10, 12, 14, 17, 19, 22, 24, 26] 99 = true := by decide +kernel

end W1
