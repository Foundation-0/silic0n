/- Kernel evaluation of the `K = 7` row of the period table. -/
import WeightBypassPebbling.ProfileTable

namespace W1

theorem row7 : checkRow 7 2 3 1 [0, 4, 8, 8, 8] 29 = true := by decide +kernel

end W1
