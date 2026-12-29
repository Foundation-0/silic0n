/- Kernel evaluation of the `K = 5` row of the period table. -/
import WeightBypassPebbling.ProfileTable

namespace W1

theorem row5 : checkRow 5 6 6 7 [0, 4, 8, 8, 9, 11, 12, 13, 14, 15, 16, 18] 155 = true := by decide +kernel

end W1
