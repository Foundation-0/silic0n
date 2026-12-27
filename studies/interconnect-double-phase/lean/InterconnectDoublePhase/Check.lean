import InterconnectDoublePhase.Energy
import InterconnectDoublePhase.IntervalAntichain
import InterconnectDoublePhase.BellmanDual
import InterconnectDoublePhase.BellmanUpper
import InterconnectDoublePhase.StaticAndStatefulDI

/-
Axiom audit. Every line printed below must list no axioms beyond `propext` and `Quot.sound`.
-/
open InterconnectDoublePhase

-- Energy
#print axioms energy_runs_opposite_exact
#print axioms energy_ab_runs
#print axioms miller_delay_le_two_of_q_zero
#print axioms miller_delay_factor_le
#print axioms relative_window_transition
#print axioms unique_mask_of_walls_and_strobe
#print axioms distinct_masks_distinct_walls

-- IntervalAntichain
#print axioms one_run_is_interval
#print axioms interval_antichain_left_injective
#print axioms antichain_at_most_n_one_run
#print axioms universal_di_energy_floor_ab
#print axioms universal_di_energy_floor
#print axioms universal_di_energy_floor_33_256

-- BellmanDual
#print axioms threshold_dual_le_subset_sum
#print axioms threshold_dual_le_subset_sum_hist
#print axioms bellman_lower_telescopes
#print axioms bellman_lower_telescopes_history
#print axioms chooseF_eq_choose
#print axioms ext_dp_eq_binomial_upto_32
#print axioms extDP_faithful
#print axioms verifyPhase1Window_sound
#print axioms phase1_certified_lower_bound

-- BellmanUpper
#print axioms bellman_upper_weighted
#print axioms bellman_upper_telescopes
#print axioms double_phase_crossover_weighted
#print axioms double_phase_crossover_exact
#print axioms crossover_exists
#print axioms verifyPhase2Policy_sound
#print axioms phase2_certified_upper_bound
#print axioms phase2_certified_crossover

-- StaticAndStatefulDI
#print axioms noAdj_iff_q_zero
#print axioms static_di_q0_lower
#print axioms static_di_q0_energy_floor
#print axioms static_di_q0_optimum_503
#print axioms pairTab_words
#print axioms stateful_code_facts
#print axioms ten_state_bellman
#print axioms diNext_step
#print axioms di_weight_exact
#print axioms di_total_le
#print axioms stateful_di_10state_beats_503
