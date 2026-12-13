/-
  Ele.ThermodynamicOrder — Non-Equilibrium Speed Limits, Finite-Temperature
  Self-Correcting Quantum Order & KYP Dissipative Attractors (Crack C)
  ==========================================================================
  Pure-`Init` Lean 4.36.0 (`zero Mathlib`, `zero sorry`, `zero axiom`,
  `zero native_decide`, `zero set_option`, `-DwarningAsError=true` clean).

  Connects `FLOW` (`Flow.CholeskySDD`, `Flow.Bundle`), `INFO` (`Info.QuantumBounds`),
  `QUA` (`Qua.HolographicMagicTheory` Theorem H4), and `ELE` (`OpenSystemDecoherence`,
  `DynamicalMagicPhase`) along Crack C:
    1. Non-Equilibrium Thermodynamic Speed Limit (`sigmaDot * L`):
       - `thermo_speed_limit_entropy_depth`: cumulative entropy budget `L * sigmaMin ≤ L * sigmaDot`.
       - `passive_zero_drive_depth_collapse`: zero-drive passive relaxation (`τ < d`) collapses
         quantum magic in finite depth `L_death` (`EleOpenSystem.cascaded_ampDamp_finite_death`).
       - `driven_steady_entropy_floor`: sustaining non-classical Strange order against depolarizing
         rate `p/d` requires drive/entropy flow `sigmaDot` above `(3d + p) * sigmaDot > p * d`
         (`EleDynamicalMagic.driven_steady_strange_phase_boundary`).
    2. Finite-Temperature Self-Correcting Order & Eastin–Knill Thermodynamic Cost:
       - `self_correcting_threshold_separation`: sharp separation between the active/high-barrier
         self-correcting regime (ISS Lyapunov basin preserved for ALL depths `L`) and the
         passive/low-barrier thermalized regime (finite-depth collapse + classical CHSH cap).
       - `eastin_knill_thermo_magic_cost`: pairs `Qua.HolographicMagicTheory` Theorem H4
         (`holo3_eint_diag_transversal_no_magic`, `holo3_transversal_R_leaves_codespace`,
         `magicGateR_creates_strict_magic`) with `driven_steady_strange_phase_boundary` to show
         universal non-Clifford logical depth requires active magic-injection entropy flow `σ̇ > 0`.
    3. KYP Dissipative Attractor Convergence & ISS Perturbation Stability:
       - `kyp_sdd_contraction_margin`: instantiates `Flow.CholeskySDD.checkCholeskySDD_sound` on
         `D = s^2 I - M^T M` to certify `‖M v‖² + μ ‖v‖² ≤ s² ‖v‖²`.
       - `kyp_attractor_exponential_contraction`: exact exponential Lyapunov decay
         `denRho^L * V L ≤ numRho^L * V 0`.
       - `kyp_attractor_perturbation_stability`: exact Input-to-State Stability (ISS) basin
         retention `V L ≤ denRho * B` for all depths `L` under bounded noise `eps ≤ (denRho - numRho) * B`.
       - `kyp_bundle_sqDist_attractor_contraction` & `kyp_schmitt_deadband_retention`: connects
         KYP contraction to `Flow.Bundle.{sqDist,stepSchmitt}`.
    4. Discrete Markov Stochastic Thermodynamics & Thermodynamic Uncertainty Relation (TUR):
       - `markov_edge_ep_quad_nonneg`: exact quadratic edge entropy-production non-negativity
         `0 ≤ 2 * (f - b)^2` and detailed-balance iff zero (`f = b`).
       - `discrete_markov_tur_cauchy_schwarz`: finite `N`-edge integer TUR via
         `Flow.FiniteSum.weighted_cauchy_schwarz` and common traffic scaling `prodFin n A`,
         proving zero-EP equilibrium forbids nonzero weighted current.
       - `markov_tv_transport_speed_limit`: discrete L1 Total-Variation / Wasserstein transport
         speed limit bounding squared L1 probability change by total activity × quadratic EP.
       - `markov_3state_tur_concrete_witness`: concrete 3-state driven ring (`f = 4, b = 1,
         J = 3, A = 5` per edge) proving positive current, strict DB breaking, and exact TUR saturation.
    5. Adaptive Self-Rewriting Atlas (`@swap`) Thermodynamics:
       - `schmitt_deadband_zero_chatter_swap_cost`: zero chatter cost in `[zExit, zEnter)` vs false-vacuum trap.
       - `adaptive_swap_atlas_iss_and_budget_separation`: exact iff budget threshold + KYP ISS retention.
       - `adaptive_swap_markov_tur_augmented_budget`: switching-entropy-augmented TUR + 3-way witness.
-/
import OpenSystemDecoherence
import DynamicalMagicPhase
import Info.QuantumBounds
import Flow.CholeskySDD
import Flow.Bundle

namespace Ele.ThermodynamicOrder

open Qua.WignerMagicTheory
open Qua.HolographicMagicTheory
open EleOpenSystem
open EleDynamicalMagic
open Info.QuantumBounds
open Flow.CholeskySDD
open Flow.Bundle

/-! ## Section 1: Non-Equilibrium Thermodynamic Speed Limit & Driven Steady Order -/

/-- Cumulative entropy-production speed limit over logical depth `L`:
    every computation sustaining per-step entropy production at least `sigmaMin ≥ 0`
    expends cumulative thermodynamic budget at least `L * sigmaMin ≤ L * sigmaDot`. -/
theorem thermo_speed_limit_entropy_depth
    (sigmaDot sigmaMin : Int) (L : Nat)
    (hSig : sigmaMin ≤ sigmaDot) (hPos : 0 ≤ sigmaMin) :
    0 ≤ (L : Int) * sigmaMin ∧ (L : Int) * sigmaMin ≤ (L : Int) * sigmaDot :=
  ⟨Int.mul_nonneg (Int.natCast_nonneg L) hPos,
   Int.mul_le_mul_of_nonneg_left hSig (Int.natCast_nonneg L)⟩

/-- Effective per-stage channel transmittance under passive baseline `τ` and active
    drive compensation `sigmaDot` (`0` drive yields passive `τ`). -/
def drivenEffectiveTau (τ sigmaDot : Int) : Int :=
  τ + sigmaDot

/-- **Passive Zero-Drive Depth Collapse**:
    When active thermodynamic drive vanishes (`sigmaDot = 0`), any strict passive
    relaxation (`0 ≤ τ < d`) collapses quantum magic into `WignerNonneg` at a
    constructive finite logical depth `L_death` (`EleOpenSystem.cascaded_ampDamp_finite_death`). -/
theorem passive_zero_drive_depth_collapse
    (τ d sigmaDot : Int) (hd : 0 < d) (hτ0 : 0 ≤ τ) (hτd : τ < d)
    (hPassive : sigmaDot = 0) :
    drivenEffectiveTau τ sigmaDot = τ ∧
    ∃ L_death : Nat,
      WignerNonneg
        (ampDampExcitedDensity (d ^ L_death - (drivenEffectiveTau τ sigmaDot) ^ L_death)
          (d ^ L_death) (Int.pow_pos hd) strangeDensity) := by
  have hTau : drivenEffectiveTau τ sigmaDot = τ := by
    unfold drivenEffectiveTau
    omega
  rw [hTau]
  exact ⟨rfl, cascaded_ampDamp_finite_death τ d hd hτ0 hτd⟩

/-- **Driven Steady-State Entropy Floor**:
    Under depolarizing rate `p / d`, non-equilibrium magic injection / entropy flow
    `sigmaDot = η` sustains steady-state Strange order (`¬ WignerNonneg`) if and only if
    `(3 d + p) * sigmaDot > p * d` (`EleDynamicalMagic.driven_steady_strange_phase_boundary`). -/
theorem driven_steady_entropy_floor
    (p sigmaDot d : Int) (hd : 0 < d) (hp0 : 0 ≤ p) (hpd : p ≤ d)
    (hSig0 : 0 ≤ sigmaDot) (hSigD : sigmaDot ≤ d)
    (hLive : 0 < sigmaDot * d + (d - sigmaDot) * p) :
    ¬ WignerNonneg
        (depolarizeDensity ((d - sigmaDot) * p) (sigmaDot * d + (d - sigmaDot) * p)
          hLive strangeDensity) ↔
      p * d < (3 * d + p) * sigmaDot := by
  have hBound := driven_steady_strange_phase_boundary p sigmaDot d hd hp0 hpd hSig0 hSigD hLive
  constructor
  · intro hMagic
    by_cases hLe : (3 * d + p) * sigmaDot ≤ p * d
    · exact False.elim (hMagic (hBound.mpr hLe))
    · omega
  · intro hGt hClass
    have hLe := hBound.mp hClass
    omega

/-- Concrete equal-mana driven separation witness (`p = 3, d = 3, sigmaDot = 1`):
    Strange retains non-classical order while equal-mana Norrell thermalizes. -/
theorem driven_steady_entropy_separates_equal_mana :
    let p : Int := 3
    let sigmaDot : Int := 1
    let d : Int := 3
    let hLive : 0 < sigmaDot * d + (d - sigmaDot) * p := by omega
    ¬ WignerNonneg (depolarizeDensity ((d - sigmaDot) * p) (sigmaDot * d + (d - sigmaDot) * p)
        hLive strangeDensity) ∧
      WignerNonneg (depolarizeDensity ((d - sigmaDot) * p) (sigmaDot * d + (d - sigmaDot) * p)
        hLive norrellDensity) :=
  driven_steady_separates_strange_norrell

/-! ## Section 2: Finite-Temperature Self-Correcting Order & Eastin–Knill Cost -/

/-- Topological energy barrier model: constant `1` for 2D codes vs. linear `d` for
    3D self-correcting quantum memories (`Balasubramanian–Davydova–Lin` motif). -/
def topoBarrier (is3D : Bool) (d : Nat) : Int :=
  if is3D then (d : Int) else 1

/-- **KYP Exponential Contraction** (used in self-correction & Section 3):
    If `denRho * V (k + 1) ≤ numRho * V k` with `0 ≤ numRho < denRho`, then
    `(denRho ^ L) * V L ≤ (numRho ^ L) * V 0` for arbitrary logical depth `L`. -/
theorem kyp_attractor_exponential_contraction
    (numRho denRho : Int) (hPos : 0 ≤ numRho) (hCon : numRho < denRho)
    (V : Nat → Int) (hStep : ∀ k, denRho * V (k + 1) ≤ numRho * V k) :
    ∀ L : Nat, (denRho ^ L) * V L ≤ (numRho ^ L) * V 0
  | 0 => by simp
  | L + 1 => by
    have ih := kyp_attractor_exponential_contraction numRho denRho hPos hCon V hStep L
    have hDenPowNonneg : 0 ≤ denRho ^ L := Int.pow_nonneg (by omega)
    have hStepL := hStep L
    have h1 : (denRho ^ L) * (denRho * V (L + 1)) ≤ (denRho ^ L) * (numRho * V L) :=
      Int.mul_le_mul_of_nonneg_left hStepL hDenPowNonneg
    have h2 : numRho * ((denRho ^ L) * V L) ≤ numRho * ((numRho ^ L) * V 0) :=
      Int.mul_le_mul_of_nonneg_left ih hPos
    have hAssocL : (denRho ^ (L + 1)) * V (L + 1) = (denRho ^ L) * (denRho * V (L + 1)) := by
      rw [Int.pow_succ, Int.mul_assoc]
    have hMid : (denRho ^ L) * (numRho * V L) = numRho * ((denRho ^ L) * V L) := by
      rw [← Int.mul_assoc, Int.mul_comm (denRho ^ L) numRho, Int.mul_assoc]
    have hAssocR : (numRho ^ (L + 1)) * V 0 = numRho * ((numRho ^ L) * V 0) := by
      rw [Int.pow_succ, Int.mul_comm (numRho ^ L) numRho, Int.mul_assoc]
    rw [hAssocL, hAssocR]
    exact Int.le_trans h1 (by rw [hMid]; exact h2)

/-- **KYP Input-to-State Stability (ISS) Perturbation Retention**:
    Under bounded thermal/noise perturbations `eps ≤ (denRho - numRho) * B` at every step
    (`denRho * V (k + 1) ≤ numRho * V k + denRho * eps`), a KYP dissipative attractor
    starting in basin `V 0 ≤ denRho * B` NEVER escapes `denRho * B` for ANY depth `L`. -/
theorem kyp_attractor_perturbation_stability
    (numRho denRho eps B : Int) (hPos : 0 ≤ numRho) (hCon : numRho < denRho)
    (hEps : 0 ≤ eps) (hBasin : eps ≤ (denRho - numRho) * B)
    (V : Nat → Int) (hV0 : V 0 ≤ denRho * B)
    (hPert : ∀ k, denRho * V (k + 1) ≤ numRho * V k + denRho * eps) :
    ∀ L : Nat, V L ≤ denRho * B
  | 0 => hV0
  | L + 1 => by
    have ih := kyp_attractor_perturbation_stability numRho denRho eps B
      hPos hCon hEps hBasin V hV0 hPert L
    have hDenPos : 0 < denRho := by omega
    have hStepL := hPert L
    have h1 : numRho * V L ≤ numRho * (denRho * B) :=
      Int.mul_le_mul_of_nonneg_left ih hPos
    have h2 : numRho * (denRho * B) + denRho * eps ≤ denRho * (denRho * B) := by
      have hMul : denRho * eps ≤ denRho * ((denRho - numRho) * B) :=
        Int.mul_le_mul_of_nonneg_left hBasin (by omega)
      have hId : numRho * (denRho * B) + denRho * ((denRho - numRho) * B) =
          denRho * (denRho * B) := by
        grind
      omega
    have hCombined : denRho * V (L + 1) ≤ denRho * (denRho * B) := by omega
    have hDiff : 0 ≤ denRho * (denRho * B - V (L + 1)) := by
      rw [Int.mul_sub]
      omega
    rcases Int.lt_or_le (denRho * B) (V (L + 1)) with hBad | hOk
    · have hNeg : denRho * (denRho * B - V (L + 1)) < 0 :=
        Int.mul_neg_of_pos_of_neg hDenPos (by omega)
      rw [Int.mul_sub] at hNeg
      omega
    · exact hOk

/-- **Finite-Temperature Self-Correcting Threshold Separation**:
    Combines thermal excitation load, topological barrier `barrierBonus`, active cooling
    entropy production `coolingGain * sigmaDot`, per-step disturbance `eps`, and KYP ISS stability:
      1. **(Active / Self-Correcting Regime)**: Coupling `eps` to the thermodynamic margin via
         `hNoise : eps + coolingGain * sigmaDot + barrierBonus ≤ thermLoad + (denRho - numRho) * B`,
         whenever `thermLoad ≤ coolingGain * sigmaDot + barrierBonus`, `eps ≤ (denRho - numRho) * B`
         follows directly and the KYP decoder preserves basin `V L ≤ denRho * B` for ALL depths `L`.
      2. **(Passive / Sub-Threshold Collapse Regime)**: Conversely, when drive is absent
         (`sigmaDot = 0`) or cooling + barrier fails to clear thermal load
         (`coolingGain * sigmaDot + barrierBonus < thermLoad`) with `0 ≤ τ < d`, `ELE` channel
         contraction drives quantum magic to `WignerNonneg` at finite `L_crit`, and classical
         local correlations fall beneath the Fine/CHSH ceiling (`Info.QuantumBounds.fine_chsh_sq_ceiling`). -/
theorem self_correcting_threshold_separation
    (thermLoad coolingGain sigmaDot barrierBonus eps : Int)
    (numRho denRho B : Int) (hPos : 0 ≤ numRho) (hCon : numRho < denRho)
    (hEps : 0 ≤ eps)
    (hNoise : eps + coolingGain * sigmaDot + barrierBonus ≤ thermLoad + (denRho - numRho) * B)
    (V : Nat → Int) (hV0 : V 0 ≤ denRho * B)
    (hPert : ∀ k, denRho * V (k + 1) ≤ numRho * V k + denRho * eps)
    (τ d : Int) (hd : 0 < d) (hτ0 : 0 ≤ τ) :
    (thermLoad ≤ coolingGain * sigmaDot + barrierBonus →
      eps ≤ (denRho - numRho) * B ∧ (∀ L : Nat, V L ≤ denRho * B)) ∧
    (((sigmaDot = 0 ∧ τ < d) ∨ (coolingGain * sigmaDot + barrierBonus < thermLoad ∧ τ < d)) →
      ∃ L_crit : Nat,
        WignerNonneg
          (ampDampExcitedDensity (d ^ L_crit - τ ^ L_crit) (d ^ L_crit)
            (Int.pow_pos hd) strangeDensity) ∧
        (∀ s : CHSHStrata, s.chshNum * s.chshNum ≤ 4 * (s.total : Int) * (s.total : Int))) := by
  refine ⟨?_, ?_⟩
  · intro hSafe
    have hBasin : eps ≤ (denRho - numRho) * B := by omega
    exact ⟨hBasin, kyp_attractor_perturbation_stability numRho denRho eps B
      hPos hCon hEps hBasin V hV0 hPert⟩
  · intro hSub
    rcases hSub with ⟨hZero, hτLt⟩ | ⟨_hGap, hτLt⟩
    · obtain ⟨_, L_crit, hW⟩ := passive_zero_drive_depth_collapse τ d sigmaDot hd hτ0 hτLt hZero
      rw [drivenEffectiveTau, hZero, Int.add_zero] at hW
      exact ⟨L_crit, hW, fun s => fine_chsh_sq_ceiling s⟩
    · obtain ⟨L_crit, hW⟩ := cascaded_ampDamp_finite_death τ d hd hτ0 hτLt
      exact ⟨L_crit, hW, fun s => fine_chsh_sq_ceiling s⟩

/-- Concrete 3D (`Δ_B = d`) vs. 2D (`Δ_B = 1`) self-correcting barrier witness at `d = 5`:
    At thermal load `4` and zero drive `sigmaDot = 0`, 3D topological order clears the
    thermal barrier (`4 ≤ 5`), whereas 2D topological order falls strictly short (`1 < 4`). -/
theorem self_correcting_3d_vs_2d_barrier_witness :
    let d : Nat := 5
    let thermLoad : Int := 4
    thermLoad ≤ topoBarrier true d ∧ topoBarrier false d < thermLoad := by
  decide

/-- **Eastin–Knill Thermodynamic Magic Cost (Theorem H4 × Theorem M1)**:
    By `Qua.HolographicMagicTheory.holo3_eint_diag_transversal_no_magic` (Theorem H4c),
    every transversal `Z[ω]`-unit diagonal gate preserving the `AME(4,3)` code space maps
    all 12 stabilizer states into `WignerNonneg` (zero magic). Meanwhile, non-Clifford `R`
    creates strict magic (`magicGateR_creates_strict_magic`) yet leaks outside the code space
    (`holo3_transversal_R_leaves_codespace`). Consequently, sustaining non-classical Strange
    magic under depolarizing error `0 < p ≤ d` demands strictly positive magic-injection
    entropy flow `0 < sigmaDot` exceeding `p * d < (3 * d + p) * sigmaDot`. -/
theorem eastin_knill_thermo_magic_cost
    (d0 d1 d2 : EInt) (hn0 : EInt.normSq d0 = 1) (hn1 : EInt.normSq d1 = 1)
    (hn2 : EInt.normSq d2 = 1)
    (hCode : ∃ ψ : Vec3,
      applyTransversalDiag d0 d1 d2 (holo3Encode (zEigenVec 0)) = holo3Encode ψ)
    (p sigmaDot d : Int) (hd : 0 < d) (hpPos : 0 < p) (hpd : p ≤ d)
    (hSig0 : 0 ≤ sigmaDot) (hSigD : sigmaDot ≤ d)
    (hLive : 0 < sigmaDot * d + (d - sigmaDot) * p)
    (hKeepMagic : ¬ WignerNonneg
      (depolarizeDensity ((d - sigmaDot) * p) (sigmaDot * d + (d - sigmaDot) * p)
        hLive strangeDensity)) :
    (∀ i : Fin 12,
      let v' := Mat3.mulVec (diagMat3 d0 d1 d2) (stabilizerVec i)
      WignerNonneg ⟨Mat3.outer v' v', stabilizerNormSq i, stabilizer_normSq_pos i⟩) ∧
    (∀ ψ : Vec3, rEnc0 ≠ holo3Encode ψ) ∧
    (0 < sigmaDot ∧ p * d < (3 * d + p) * sigmaDot) := by
  have hNoGo := holo3_eint_diag_transversal_no_magic d0 d1 d2 hn0 hn1 hn2 hCode
  have hR := holo3_transversal_R_leaves_codespace.2.2.2.2.2.1
  have hFloor := (driven_steady_entropy_floor p sigmaDot d hd (by omega) hpd hSig0 hSigD hLive).mp hKeepMagic
  have hSigPos : 0 < sigmaDot := by
    by_cases h0 : sigmaDot = 0
    · rw [h0] at hFloor
      have hpdPos : 0 < p * d := Int.mul_pos hpPos hd
      omega
    · omega
  exact ⟨hNoGo, hR, hSigPos, hFloor⟩

/-! ## Section 3: KYP Dissipative Attractor Contraction via `Flow.CholeskySDD` & `Flow.Bundle` -/

/-- Exact integer matrix-vector product `M v` over `Fin n → Int`. -/
def mulVecMat (n : Nat) (M_rows : List (List Int)) (v : Fin n → Int) : Fin n → Int :=
  fun i => Flow.FiniteSum.sumFin n (fun j => matAt M_rows i j * v j)

/-- **KYP SDD Contraction Margin (`Flow.CholeskySDD`)**:
    Instantiating `Flow.CholeskySDD.checkCholeskySDD_sound` on the discrete-time KYP
    dissipation matrix `D = s^2 I - M^T M` with strictly positive margin `0 < mu` certifies
    `‖M v‖² + mu ‖v‖² ≤ s² ‖v‖²` for ALL state vectors `v : Fin n → Int`. -/
theorem kyp_sdd_contraction_margin
    (n : Nat) (s mu : Int) (M_rows D_rows L_tri : List (List Int))
    (hDissipDef : ∀ v : Fin n → Int,
      matQuad n (matAt D_rows) v =
        s * s * vecNormSq n v - vecNormSq n (mulVecMat n M_rows v))
    (hCheck : checkCholeskySDD n D_rows L_tri mu = true)
    (hMu : 0 < mu) (v : Fin n → Int) :
    vecNormSq n (mulVecMat n M_rows v) + mu * vecNormSq n v ≤ s * s * vecNormSq n v ∧
    (0 < vecNormSq n v → vecNormSq n (mulVecMat n M_rows v) < s * s * vecNormSq n v) := by
  have hSound := checkCholeskySDD_sound n D_rows L_tri mu hCheck v
  have hD := hDissipDef v
  refine ⟨by omega, fun hv => ?_⟩
  have hPosTerm : 0 < mu * vecNormSq n v := Int.mul_pos hMu hv
  omega

/-- Concrete 2×2 KYP contraction certificate witness (`s = 4`, `M = [[1, 1], [-1, 1]]`,
    `M^T M = 2 I`, `D = 16 I - 2 I = 14 I`, `L = [[3, 0], [0, 3]]`, `mu = 5`):
    verifies `‖M v‖² + 5 ‖v‖² ≤ 16 ‖v‖²` via `checkCholeskySDD_sound`. -/
theorem kyp_concrete_2x2_contraction_witness (v : Fin 2 → Int) :
    let M_rows : List (List Int) := [[1, 1], [-1, 1]]
    vecNormSq 2 (mulVecMat 2 M_rows v) + 5 * vecNormSq 2 v ≤ 16 * vecNormSq 2 v := by
  intro M_rows
  let D_rows : List (List Int) := [[14, 0], [0, 14]]
  let L_tri : List (List Int) := [[3, 0], [0, 3]]
  have hCheck : checkCholeskySDD 2 D_rows L_tri 5 = true := by decide
  have hDissip : ∀ w : Fin 2 → Int,
      matQuad 2 (matAt D_rows) w =
        4 * 4 * vecNormSq 2 w - vecNormSq 2 (mulVecMat 2 M_rows w) := by
    intro w
    dsimp [matQuad, vecNormSq, mulVecMat, matAt, M_rows, D_rows,
      Flow.FiniteSum.sumFin, Flow.FiniteSum.sumPrefix]
    simp only [List.getD, List.getElem?_cons_zero, List.getElem?_cons_succ, Option.getD]
    grind
  exact (kyp_sdd_contraction_margin 2 4 5 M_rows D_rows L_tri hDissip hCheck (by omega) v).1

/-- **Bundle Fiber Distance Contraction (`Flow.Bundle.sqDist`)**:
    Under a KYP 1D contractive update `den * |x' - x*| ≤ num * |x - x*|`, the exact
    `Flow.Bundle.sqDist` Lyapunov potential contracts at squared rate `(num / den)^2 < 1`,
    and `Flow.Bundle.stepSchmitt` preserves the decoded attractor state inside `[zExit, zEnter)`. -/
theorem kyp_bundle_sqDist_attractor_contraction
    (x xNext xStar num den : Int) (hPos : 0 ≤ num) (hCon : num < den)
    (hLin : den * Int.natAbs (xNext - xStar) ≤ num * Int.natAbs (x - xStar))
    (zExit zEnter snr : Nat) (active : Bool) (hGe : zExit ≤ snr) (hLt : snr < zEnter) :
    (den * den) * (sqDist xNext xStar : Int) ≤ (num * num) * (sqDist x xStar : Int) ∧
    num * num < den * den ∧
    stepSchmitt zExit zEnter snr active = active := by
  have hAbsNext : (0 : Int) ≤ Int.natAbs (xNext - xStar) := Int.natCast_nonneg _
  have hAbsCurr : (0 : Int) ≤ Int.natAbs (x - xStar) := Int.natCast_nonneg _
  have hLhsNonneg : 0 ≤ den * (Int.natAbs (xNext - xStar) : Int) :=
    Int.mul_nonneg (by omega) hAbsNext
  have hSq :
      (den * (Int.natAbs (xNext - xStar) : Int)) * (den * (Int.natAbs (xNext - xStar) : Int)) ≤
      (num * (Int.natAbs (x - xStar) : Int)) * (num * (Int.natAbs (x - xStar) : Int)) :=
    Int.mul_le_mul hLin hLin hLhsNonneg (Int.mul_nonneg hPos hAbsCurr)
  have hIdL :
      (den * (Int.natAbs (xNext - xStar) : Int)) * (den * (Int.natAbs (xNext - xStar) : Int)) =
      (den * den) * (sqDist xNext xStar : Int) := by
    unfold sqDist
    rw [Int.natCast_mul]
    grind
  have hIdR :
      (num * (Int.natAbs (x - xStar) : Int)) * (num * (Int.natAbs (x - xStar) : Int)) =
      (num * num) * (sqDist x xStar : Int) := by
    unfold sqDist
    rw [Int.natCast_mul]
    grind
  have hSqLt : num * num < den * den := by
    have h1 : num * num ≤ num * den := Int.mul_le_mul_of_nonneg_left (by omega) hPos
    have h2 : num * den < den * den := Int.mul_lt_mul_of_pos_right hCon (by omega)
    omega
  rw [hIdL, hIdR] at hSq
  exact ⟨hSq, hSqLt, schmitt_deadband_preserves_state zExit zEnter snr active hGe hLt⟩

/-! ## Section 4: Discrete Markov Stochastic Thermodynamics & TUR -/

/-- Prefix product over `Fin N → Int`, mirroring `Flow.FiniteSum.sumPrefix`. -/
def prodPrefix {N : Nat} (f : Fin N → Int) : Nat → Int
  | 0 => 1
  | k + 1 => prodPrefix f k * if h : k < N then f ⟨k, h⟩ else 1

/-- Finite product `Π_{k : Fin N} f k`. -/
def prodFin (N : Nat) (f : Fin N → Int) : Int :=
  prodPrefix f N

/-- Complementary edge product `Π_{k ≠ e} f k` for clearing traffic denominators `A e`. -/
def otherProdFin (N : Nat) (f : Fin N → Int) (e : Fin N) : Int :=
  prodFin N (fun k => if k = e then 1 else f k)

private theorem prodPrefix_pos {N : Nat} (f : Fin N → Int) (hf : ∀ k, 0 < f k) (m : Nat) :
    0 < prodPrefix f m := by
  induction m with
  | zero => simp [prodPrefix]
  | succ m ih =>
    simp only [prodPrefix]
    split
    · exact Int.mul_pos ih (hf _)
    · exact Int.mul_pos ih (by omega)

private theorem prodFin_pos {N : Nat} (f : Fin N → Int) (hf : ∀ k, 0 < f k) :
    0 < prodFin N f :=
  prodPrefix_pos f hf N

private theorem otherProdFin_pos {N : Nat} (f : Fin N → Int) (hf : ∀ k, 0 < f k) (e : Fin N) :
    0 < otherProdFin N f e := by
  apply prodFin_pos
  intro k
  split
  · omega
  · exact hf k

private theorem prodPrefix_congr {N : Nat} {f g : Fin N → Int} (h : ∀ k, f k = g k) (m : Nat) :
    prodPrefix f m = prodPrefix g m := by
  induction m with
  | zero => rfl
  | succ m ih =>
    simp only [prodPrefix, ih]
    split
    · rw [h]
    · rfl

private theorem prodPrefix_mul {N : Nat} (f g : Fin N → Int) (m : Nat) :
    prodPrefix (fun k => f k * g k) m = prodPrefix f m * prodPrefix g m := by
  induction m with
  | zero => simp [prodPrefix]
  | succ m ih =>
    simp only [prodPrefix, ih]
    split
    · grind
    · simp

private theorem prodPrefix_single_hit {N : Nat} (idx : Fin N) (v : Int) (m : Nat) (hm : m ≤ N) :
    prodPrefix (fun k : Fin N => if k = idx then v else 1) m =
      if idx.val < m then v else 1 := by
  induction m with
  | zero => simp [prodPrefix]
  | succ m ih =>
    have hmN : m < N := hm
    have hmLe : m ≤ N := Nat.le_of_lt hmN
    simp only [prodPrefix, hmN, ↓reduceDIte, ih hmLe]
    by_cases hlt : idx.val < m
    · have hlt1 : idx.val < m + 1 := by omega
      have hne : (⟨m, hmN⟩ : Fin N) ≠ idx := by
        intro heq
        have hv := congrArg Fin.val heq
        dsimp at hv
        omega
      simp [hlt, hlt1, hne]
    · by_cases heqv : idx.val = m
      · have hlt1 : idx.val < m + 1 := by omega
        have heq : (⟨m, hmN⟩ : Fin N) = idx := by
          ext; exact heqv.symm
        simp [hlt, hlt1, heq]
      · have hlt1 : ¬(idx.val < m + 1) := by omega
        have hne : (⟨m, hmN⟩ : Fin N) ≠ idx := by
          intro heq
          have hv := congrArg Fin.val heq
          dsimp at hv
          omega
        simp [hlt, hlt1, hne]

private theorem prodFin_single_hit {N : Nat} (idx : Fin N) (v : Int) :
    prodFin N (fun k : Fin N => if k = idx then v else 1) = v := by
  unfold prodFin
  rw [prodPrefix_single_hit idx v N (Nat.le_refl N)]
  simp [idx.isLt]

private theorem mul_otherProdFin {N : Nat} (f : Fin N → Int) (e : Fin N) :
    f e * otherProdFin N f e = prodFin N f := by
  have h1 : f e = prodFin N (fun k => if k = e then f e else 1) :=
    (prodFin_single_hit e (f e)).symm
  unfold otherProdFin prodFin
  rw [h1]
  unfold prodFin
  rw [← prodPrefix_mul]
  apply prodPrefix_congr
  intro k
  by_cases hk : k = e
  · subst hk; simp
  · simp [hk]

private theorem int_le_of_mul_le_mul_pos_left {p x y : Int} (hp : 0 < p) (h : p * x ≤ p * y) :
    x ≤ y := by
  rcases Int.lt_or_le y x with hBad | hOk
  · have hNeg : p * (y - x) < 0 := Int.mul_neg_of_pos_of_neg hp (by omega)
    rw [Int.mul_sub] at hNeg
    omega
  · exact hOk

private theorem int_eq_zero_of_mul_sq_nonpos {p x : Int} (hp : 0 < p) (h : p * (x * x) ≤ 0) :
    x = 0 := by
  have hSqNonneg : 0 ≤ x * x := Flow.FiniteSum.int_sq_nonneg x
  have hProdNonneg : 0 ≤ p * (x * x) := Int.mul_nonneg (by omega) hSqNonneg
  have hZero : p * (x * x) = 0 := by omega
  rcases Int.mul_eq_zero.mp hZero with hp0 | hxx0
  · omega
  · rcases Int.mul_eq_zero.mp hxx0 with hx0 | hx0 <;> exact hx0

private theorem sumFin_nonneg_term_eq_zero {n : Nat} (g : Fin n → Int)
    (hg : ∀ e, 0 ≤ g e) (hsum : Flow.FiniteSum.sumFin n g = 0) (e : Fin n) :
    g e = 0 := by
  have hSplit := Flow.FiniteSum.sumFin_split_at n g e
  have hRest : 0 ≤ Flow.FiniteSum.sumFin n (fun j => if j = e then 0 else g j) := by
    apply Flow.FiniteSum.sumFin_nonneg
    intro j
    split
    · omega
    · exact hg j
  have hGe : 0 ≤ g e := hg e
  omega

private theorem absInt_add_le (x y : Int) :
    Flow.FiniteSum.absInt (x + y) ≤ Flow.FiniteSum.absInt x + Flow.FiniteSum.absInt y := by
  unfold Flow.FiniteSum.absInt
  by_cases hx : x < 0 <;> by_cases hy : y < 0 <;> by_cases hxy : x + y < 0 <;>
    simp [hx, hy, hxy] <;> omega

private theorem absInt_eq_natAbs (x : Int) :
    Flow.FiniteSum.absInt x = (Int.natAbs x : Int) := by
  unfold Flow.FiniteSum.absInt
  split <;> omega

private theorem absInt_mul (x y : Int) :
    Flow.FiniteSum.absInt (x * y) = Flow.FiniteSum.absInt x * Flow.FiniteSum.absInt y := by
  rw [absInt_eq_natAbs, absInt_eq_natAbs, absInt_eq_natAbs, Int.natAbs_mul, Int.natCast_mul]

private theorem absInt_sumPrefix_le {N : Nat} (g : Fin N → Int) (m : Nat) :
    Flow.FiniteSum.absInt (Flow.FiniteSum.sumPrefix g m) ≤
      Flow.FiniteSum.sumPrefix (fun i => Flow.FiniteSum.absInt (g i)) m := by
  induction m with
  | zero =>
    simp [Flow.FiniteSum.sumPrefix, Flow.FiniteSum.absInt]
  | succ m ih =>
    simp only [Flow.FiniteSum.sumPrefix]
    split
    · exact Int.le_trans (absInt_add_le _ _) (Int.add_le_add ih (Int.le_refl _))
    · simp only [Int.add_zero]
      exact Int.le_trans ih (by omega)

private theorem absInt_sumFin_le (N : Nat) (g : Fin N → Int) :
    Flow.FiniteSum.absInt (Flow.FiniteSum.sumFin N g) ≤
      Flow.FiniteSum.sumFin N (fun i => Flow.FiniteSum.absInt (g i)) :=
  absInt_sumPrefix_le g N

/-- **Exact Quadratic Edge Entropy-Production Non-Negativity & Detailed-Balance Iff Zero**:
    For forward rate `f` and backward rate `b`, the quadratic entropy-production numerator
    `2 * (f - b)^2` is always nonnegative and vanishes if and only if detailed balance holds (`f = b`). -/
theorem markov_edge_ep_quad_nonneg (f b : Int) :
    0 ≤ 2 * ((f - b) * (f - b)) ∧
    (2 * ((f - b) * (f - b)) = 0 ↔ f = b) := by
  have hSq : 0 ≤ (f - b) * (f - b) := Flow.FiniteSum.int_sq_nonneg (f - b)
  refine ⟨by omega, ?_⟩
  constructor
  · intro h0
    have hSq0 : (f - b) * (f - b) = 0 := by omega
    rcases Int.mul_eq_zero.mp hSq0 with h | h <;> omega
  · intro hEq
    subst hEq
    simp

/-- **Finite `N`-Edge Discrete Markov Thermodynamic Uncertainty Relation (TUR)**:
    For `n` Markov edges with forward/backward rates `f e, b e`, positive edge traffic
    `A e := f e + b e > 0`, net current `J e := f e - b e`, and current weights `d e`,
    common traffic scaling `P := Π_k A k` and `Q e := Π_{k ≠ e} A k` certify:
      1. `0 < P` and `0 ≤ ∑_e J_e^2` and `0 ≤ ∑_e 2 J_e^2 Q_e`;
      2. Exact integer Cauchy–Schwarz TUR bound:
         `2 * P * (∑_e d_e J_e)^2 ≤ (∑_e d_e^2 A_e) * (∑_e 2 J_e^2 Q_e)`;
      3. Zero-EP equilibrium (`∑_e 2 J_e^2 Q_e = 0`) forbids nonzero weighted current
         (`∑_e d_e J_e = 0`) and enforces edgewise detailed balance (`∀ e, f e = b e`). -/
theorem discrete_markov_tur_cauchy_schwarz
    (n : Nat) (f b d : Fin n → Int) (hTraffic : ∀ e : Fin n, 0 < f e + b e) :
    let A : Fin n → Int := fun e => f e + b e
    let J : Fin n → Int := fun e => f e - b e
    let P : Int := prodFin n A
    let Q : Fin n → Int := fun e => otherProdFin n A e
    let weightedCurrent : Int := Flow.FiniteSum.sumFin n (fun e => d e * J e)
    let weightedTrafficVar : Int := Flow.FiniteSum.sumFin n (fun e => d e * d e * A e)
    let sigmaQuadScaled : Int := Flow.FiniteSum.sumFin n (fun e => 2 * (J e * J e) * Q e)
    0 < P ∧
    0 ≤ Flow.FiniteSum.sumFin n (fun e => J e * J e) ∧
    0 ≤ sigmaQuadScaled ∧
    2 * P * (weightedCurrent * weightedCurrent) ≤ weightedTrafficVar * sigmaQuadScaled ∧
    (sigmaQuadScaled = 0 → weightedCurrent = 0 ∧ (∀ e : Fin n, f e = b e)) := by
  intro A J P Q weightedCurrent weightedTrafficVar sigmaQuadScaled
  have hPPos : 0 < P := prodFin_pos A hTraffic
  have hQPos : ∀ e, 0 < Q e := otherProdFin_pos A hTraffic
  have hSumSqNonneg : 0 ≤ Flow.FiniteSum.sumFin n (fun e => J e * J e) :=
    Flow.FiniteSum.sumFin_nonneg n _ (fun e => Flow.FiniteSum.int_sq_nonneg (J e))
  have hSigTermNonneg : ∀ e, 0 ≤ 2 * (J e * J e) * Q e := fun e =>
    Int.mul_nonneg (by have := Flow.FiniteSum.int_sq_nonneg (J e); omega) (by have := hQPos e; omega)
  have hSigNonneg : 0 ≤ sigmaQuadScaled :=
    Flow.FiniteSum.sumFin_nonneg n _ hSigTermNonneg
  have hCS := Flow.FiniteSum.weighted_cauchy_schwarz A d (fun e => Q e * J e)
    (fun e => by dsimp [A]; have := hTraffic e; omega)
  have hAQ : ∀ e, A e * Q e = P := fun e => mul_otherProdFin A e
  have hSxy : Flow.FiniteSum.sumFin n (fun e => A e * (d e * (Q e * J e))) = P * weightedCurrent := by
    calc
      Flow.FiniteSum.sumFin n (fun e => A e * (d e * (Q e * J e)))
          = Flow.FiniteSum.sumFin n (fun e => P * (d e * J e)) := by
            apply Flow.FiniteSum.sumFin_congr
            intro e
            calc
              A e * (d e * (Q e * J e)) = (A e * Q e) * (d e * J e) := by grind
              _ = P * (d e * J e) := by rw [hAQ e]
      _ = P * weightedCurrent := Flow.FiniteSum.sumFin_mul_left n P (fun e => d e * J e)
  have hSxx : Flow.FiniteSum.sumFin n (fun e => A e * (d e * d e)) = weightedTrafficVar := by
    apply Flow.FiniteSum.sumFin_congr
    intro e
    grind
  have hSyy :
      Flow.FiniteSum.sumFin n (fun e => A e * ((Q e * J e) * (Q e * J e))) =
        P * Flow.FiniteSum.sumFin n (fun e => J e * J e * Q e) := by
    calc
      Flow.FiniteSum.sumFin n (fun e => A e * ((Q e * J e) * (Q e * J e)))
          = Flow.FiniteSum.sumFin n (fun e => P * (J e * J e * Q e)) := by
            apply Flow.FiniteSum.sumFin_congr
            intro e
            calc
              A e * ((Q e * J e) * (Q e * J e)) = (A e * Q e) * (J e * J e * Q e) := by grind
              _ = P * (J e * J e * Q e) := by rw [hAQ e]
      _ = P * Flow.FiniteSum.sumFin n (fun e => J e * J e * Q e) :=
            Flow.FiniteSum.sumFin_mul_left n P (fun e => J e * J e * Q e)
  rw [hSxy, hSxx, hSyy] at hCS
  have hMulP :
      P * (P * (weightedCurrent * weightedCurrent)) ≤
        P * (weightedTrafficVar * Flow.FiniteSum.sumFin n (fun e => J e * J e * Q e)) := by
    calc
      P * (P * (weightedCurrent * weightedCurrent))
          = (P * weightedCurrent) * (P * weightedCurrent) := by grind
      _ ≤ weightedTrafficVar * (P * Flow.FiniteSum.sumFin n (fun e => J e * J e * Q e)) := hCS
      _ = P * (weightedTrafficVar * Flow.FiniteSum.sumFin n (fun e => J e * J e * Q e)) := by grind
  have hUncancelled :
      P * (weightedCurrent * weightedCurrent) ≤
        weightedTrafficVar * Flow.FiniteSum.sumFin n (fun e => J e * J e * Q e) :=
    int_le_of_mul_le_mul_pos_left hPPos hMulP
  have hSigFactor :
      sigmaQuadScaled = 2 * Flow.FiniteSum.sumFin n (fun e => J e * J e * Q e) := by
    calc
      sigmaQuadScaled = Flow.FiniteSum.sumFin n (fun e => 2 * (J e * J e * Q e)) := by
            apply Flow.FiniteSum.sumFin_congr; intro e; grind
      _ = 2 * Flow.FiniteSum.sumFin n (fun e => J e * J e * Q e) :=
            Flow.FiniteSum.sumFin_mul_left n 2 (fun e => J e * J e * Q e)
  have hTur : 2 * P * (weightedCurrent * weightedCurrent) ≤ weightedTrafficVar * sigmaQuadScaled := by
    have h2 :
        2 * (P * (weightedCurrent * weightedCurrent)) ≤
          2 * (weightedTrafficVar * Flow.FiniteSum.sumFin n (fun e => J e * J e * Q e)) :=
      Int.mul_le_mul_of_nonneg_left hUncancelled (by omega)
    rw [hSigFactor]
    grind
  refine ⟨hPPos, hSumSqNonneg, hSigNonneg, hTur, ?_⟩
  intro hSig0
  rw [hSig0, Int.mul_zero] at hTur
  have hCurr0 : weightedCurrent = 0 :=
    int_eq_zero_of_mul_sq_nonpos (by omega : 0 < 2 * P) hTur
  refine ⟨hCurr0, ?_⟩
  intro e
  have hTerm0 : 2 * (J e * J e) * Q e = 0 :=
    sumFin_nonneg_term_eq_zero _ hSigTermNonneg hSig0 e
  have hTermLe : Q e * (J e * J e) ≤ 0 := by
    have hSq : 0 ≤ J e * J e := Flow.FiniteSum.int_sq_nonneg (J e)
    have hEq : 2 * (Q e * (J e * J e)) = 2 * (J e * J e) * Q e := by grind
    omega
  have hJe0 : J e = 0 := int_eq_zero_of_mul_sq_nonpos (hQPos e) hTermLe
  change f e - b e = 0 at hJe0
  omega

/-- Net graph edge flux entering vertex `i` under incidence `(src e → dst e)`. -/
def markovNetFlux {nV nE : Nat} (src dst : Fin nE → Fin nV) (J : Fin nE → Int) (i : Fin nV) : Int :=
  Flow.FiniteSum.sumFin nE (fun e =>
    ((if dst e = i then (1 : Int) else 0) - (if src e = i then (1 : Int) else 0)) * J e)

/-- **Discrete L1 Total-Variation / Wasserstein Transport Speed Limit**:
    On an `nV`-state, `nE`-edge Markov graph satisfying the discrete continuity equation
    `dp i = markovNetFlux src dst J i`, the L1 probability change `L1(dp) = ∑_i |dp i|`
    satisfies `L1(dp) ≤ 2 * ∑_e |J_e|`, the Wasserstein-1 flow speed limit
    `2 * P * (∑_e |J_e|)^2 ≤ totalActivity * sigmaQuadScaled`, and the Total-Variation
    speed limit bounding squared L1 probability change by `2 * totalActivity * sigmaQuadScaled`. -/
theorem markov_tv_transport_speed_limit
    (nV nE : Nat) (src dst : Fin nE → Fin nV) (f b : Fin nE → Int) (dp : Fin nV → Int)
    (hTraffic : ∀ e : Fin nE, 0 < f e + b e)
    (hCont : ∀ i : Fin nV, dp i = markovNetFlux src dst (fun e => f e - b e) i) :
    let A : Fin nE → Int := fun e => f e + b e
    let J : Fin nE → Int := fun e => f e - b e
    let P : Int := prodFin nE A
    let Q : Fin nE → Int := fun e => otherProdFin nE A e
    let l1Change : Int := Flow.FiniteSum.sumFin nV (fun i => Flow.FiniteSum.absInt (dp i))
    let flowTransport : Int := Flow.FiniteSum.sumFin nE (fun e => Flow.FiniteSum.absInt (J e))
    let totalActivity : Int := Flow.FiniteSum.sumFin nE A
    let sigmaQuadScaled : Int := Flow.FiniteSum.sumFin nE (fun e => 2 * (J e * J e) * Q e)
    0 ≤ l1Change ∧
    0 ≤ flowTransport ∧
    l1Change ≤ 2 * flowTransport ∧
    2 * P * (flowTransport * flowTransport) ≤ totalActivity * sigmaQuadScaled ∧
    P * (l1Change * l1Change) ≤ 2 * totalActivity * sigmaQuadScaled ∧
    (sigmaQuadScaled = 0 → l1Change = 0 ∧ (∀ i : Fin nV, dp i = 0)) := by
  intro A J P Q l1Change flowTransport totalActivity sigmaQuadScaled
  let inc : Fin nV → Fin nE → Int := fun i e =>
    (if dst e = i then (1 : Int) else 0) - (if src e = i then (1 : Int) else 0)
  have hL1Nonneg : 0 ≤ l1Change :=
    Flow.FiniteSum.sumFin_nonneg nV _ (fun i => Flow.FiniteSum.absInt_nonneg (dp i))
  have hFlowNonneg : 0 ≤ flowTransport :=
    Flow.FiniteSum.sumFin_nonneg nE _ (fun e => Flow.FiniteSum.absInt_nonneg (J e))
  have hNodeBound : ∀ i : Fin nV,
      Flow.FiniteSum.absInt (dp i) ≤
        Flow.FiniteSum.sumFin nE (fun e => Flow.FiniteSum.absInt (inc i e) * Flow.FiniteSum.absInt (J e)) := by
    intro i
    rw [hCont i]
    calc
      Flow.FiniteSum.absInt (markovNetFlux src dst J i)
          ≤ Flow.FiniteSum.sumFin nE (fun e => Flow.FiniteSum.absInt (inc i e * J e)) :=
            absInt_sumFin_le nE (fun e => inc i e * J e)
      _ = Flow.FiniteSum.sumFin nE (fun e => Flow.FiniteSum.absInt (inc i e) * Flow.FiniteSum.absInt (J e)) := by
            apply Flow.FiniteSum.sumFin_congr
            intro e
            exact absInt_mul (inc i e) (J e)
  have hIncSumBound : ∀ e : Fin nE,
      Flow.FiniteSum.sumFin nV (fun i => Flow.FiniteSum.absInt (inc i e)) ≤ 2 := by
    intro e
    have hPoint : ∀ i : Fin nV,
        Flow.FiniteSum.absInt (inc i e) ≤
          (if i = dst e then (1 : Int) else 0) + (if i = src e then (1 : Int) else 0) := by
      intro i
      dsimp [inc]
      by_cases hd : dst e = i <;> by_cases hs : src e = i <;>
        simp [hd, hs, Flow.FiniteSum.absInt] <;> split <;> omega
    have hSumLe := Flow.FiniteSum.sumFin_le_sumFin nV _ _ hPoint
    rw [Flow.FiniteSum.sumFin_add, Flow.FiniteSum.sumFin_single_hit, Flow.FiniteSum.sumFin_single_hit] at hSumLe
    omega
  have hL1Le : l1Change ≤ 2 * flowTransport := by
    calc
      l1Change ≤ Flow.FiniteSum.sumFin nV (fun i =>
          Flow.FiniteSum.sumFin nE (fun e => Flow.FiniteSum.absInt (inc i e) * Flow.FiniteSum.absInt (J e))) :=
        Flow.FiniteSum.sumFin_le_sumFin nV _ _ hNodeBound
      _ = Flow.FiniteSum.sumFin nE (fun e =>
          Flow.FiniteSum.sumFin nV (fun i => Flow.FiniteSum.absInt (inc i e) * Flow.FiniteSum.absInt (J e))) :=
        Flow.FiniteSum.sumFin_swap _
      _ = Flow.FiniteSum.sumFin nE (fun e =>
          Flow.FiniteSum.sumFin nV (fun i => Flow.FiniteSum.absInt (inc i e)) * Flow.FiniteSum.absInt (J e)) := by
        apply Flow.FiniteSum.sumFin_congr
        intro e
        exact Flow.FiniteSum.sumFin_mul_right nV (fun i => Flow.FiniteSum.absInt (inc i e))
          (Flow.FiniteSum.absInt (J e))
      _ ≤ Flow.FiniteSum.sumFin nE (fun e => 2 * Flow.FiniteSum.absInt (J e)) := by
        apply Flow.FiniteSum.sumFin_le_sumFin
        intro e
        exact Int.mul_le_mul_of_nonneg_right (hIncSumBound e) (Flow.FiniteSum.absInt_nonneg (J e))
      _ = 2 * flowTransport := Flow.FiniteSum.sumFin_mul_left nE 2 (fun e => Flow.FiniteSum.absInt (J e))
  let sgn : Fin nE → Int := fun e => if 0 ≤ J e then 1 else -1
  have hTur := discrete_markov_tur_cauchy_schwarz nE f b sgn hTraffic
  have hSgnCurr : Flow.FiniteSum.sumFin nE (fun e => sgn e * J e) = flowTransport := by
    apply Flow.FiniteSum.sumFin_congr
    intro e
    dsimp [sgn, Flow.FiniteSum.absInt]
    by_cases h0 : 0 ≤ J e
    · have hn : ¬(J e < 0) := by omega
      simp [h0, hn]
    · have hn : J e < 0 := by omega
      simp [h0, hn]
  have hSgnVar : Flow.FiniteSum.sumFin nE (fun e => sgn e * sgn e * (f e + b e)) = totalActivity := by
    apply Flow.FiniteSum.sumFin_congr
    intro e
    dsimp [sgn]
    split <;> simp [A]
  obtain ⟨hPPos, _, _, hFlowTur, hFlowZero⟩ := hTur
  have hSgnCurr' : Flow.FiniteSum.sumFin nE (fun e => sgn e * (f e - b e)) = flowTransport := hSgnCurr
  rw [hSgnCurr', hSgnVar] at hFlowTur
  rw [hSgnCurr'] at hFlowZero
  have hL1SqLe : l1Change * l1Change ≤ 4 * (flowTransport * flowTransport) := by
    have hMul := Int.mul_le_mul hL1Le hL1Le hL1Nonneg (by omega : 0 ≤ 2 * flowTransport)
    grind
  have hL1Speed : P * (l1Change * l1Change) ≤ 2 * totalActivity * sigmaQuadScaled := by
    have hPNonneg : 0 ≤ P := by dsimp [P, A]; omega
    have hP4 : P * (l1Change * l1Change) ≤ 2 * (2 * P * (flowTransport * flowTransport)) := by
      have hPMul := Int.mul_le_mul_of_nonneg_left hL1SqLe hPNonneg
      grind
    have hR2 : 2 * (2 * P * (flowTransport * flowTransport)) ≤ 2 * (totalActivity * sigmaQuadScaled) :=
      Int.mul_le_mul_of_nonneg_left hFlowTur (by omega)
    grind
  refine ⟨hL1Nonneg, hFlowNonneg, hL1Le, hFlowTur, hL1Speed, ?_⟩
  intro hSig0
  have ⟨_, hEqRates⟩ := hFlowZero hSig0
  have hDp0 : ∀ i : Fin nV, dp i = 0 := by
    intro i
    rw [hCont i]
    unfold markovNetFlux
    have hZeroFn :
        (fun e : Fin nE =>
          ((if dst e = i then (1 : Int) else 0) - (if src e = i then (1 : Int) else 0)) * (f e - b e)) =
        (fun _ : Fin nE => (0 : Int)) := by
      funext e
      have hfe := hEqRates e
      have h0 : f e - b e = 0 := by omega
      rw [h0, Int.mul_zero]
    rw [hZeroFn, Flow.FiniteSum.sumFin_zero]
  have hL1Zero : l1Change = 0 := by
    have hZeroFn :
        (fun i : Fin nV => Flow.FiniteSum.absInt (dp i)) = (fun _ : Fin nV => (0 : Int)) := by
      funext i
      rw [hDp0 i]
      simp [Flow.FiniteSum.absInt]
    change Flow.FiniteSum.sumFin nV (fun i => Flow.FiniteSum.absInt (dp i)) = 0
    rw [hZeroFn, Flow.FiniteSum.sumFin_zero]
  exact ⟨hL1Zero, hDp0⟩

/-- **Concrete 3-State Driven Ring Witness (`f = 4, b = 1, J = 3, A = 5` per edge)**:
    Certifies positive net current (`weightedCurrent = 9 > 0`), strict detailed-balance breaking
    (`0 < 2 * (f e - b e)^2` and `f e ≠ b e`), TUR inequality from `discrete_markov_tur_cauchy_schwarz`,
    and exact TUR saturation (`2 * P * weightedCurrent^2 = weightedTrafficVar * sigmaQuadScaled = 20250`,
    and uniform-denominator saturation `2 * 5 * 9^2 = 15 * 54 = 810`). -/
theorem markov_3state_tur_concrete_witness :
    let f : Fin 3 → Int := fun _ => 4
    let b : Fin 3 → Int := fun _ => 1
    let d : Fin 3 → Int := fun _ => 1
    let A : Fin 3 → Int := fun e => f e + b e
    let J : Fin 3 → Int := fun e => f e - b e
    let P : Int := prodFin 3 A
    let Q : Fin 3 → Int := fun e => otherProdFin 3 A e
    let weightedCurrent : Int := Flow.FiniteSum.sumFin 3 (fun e => d e * J e)
    let weightedTrafficVar : Int := Flow.FiniteSum.sumFin 3 (fun e => d e * d e * A e)
    let sigmaQuadScaled : Int := Flow.FiniteSum.sumFin 3 (fun e => 2 * (J e * J e) * Q e)
    let sigmaQuadUnscaled : Int := Flow.FiniteSum.sumFin 3 (fun e => 2 * (J e * J e))
    (∀ e : Fin 3, J e = 3 ∧ A e = 5 ∧ 0 < 2 * (J e * J e) ∧ f e ≠ b e) ∧
    0 < weightedCurrent ∧
    weightedCurrent = 9 ∧
    weightedTrafficVar = 15 ∧
    P = 125 ∧
    sigmaQuadScaled = 1350 ∧
    2 * P * (weightedCurrent * weightedCurrent) ≤ weightedTrafficVar * sigmaQuadScaled ∧
    2 * P * (weightedCurrent * weightedCurrent) = weightedTrafficVar * sigmaQuadScaled ∧
    2 * 5 * (weightedCurrent * weightedCurrent) = weightedTrafficVar * sigmaQuadUnscaled := by
  intro f b d A J P Q weightedCurrent weightedTrafficVar sigmaQuadScaled sigmaQuadUnscaled
  have hTraffic : ∀ e : Fin 3, 0 < f e + b e := by
    intro e; dsimp [f, b]; decide
  have hTur := (discrete_markov_tur_cauchy_schwarz 3 f b d hTraffic).2.2.2.1
  have hWC : weightedCurrent = 9 := by
    dsimp [weightedCurrent, Flow.FiniteSum.sumFin, Flow.FiniteSum.sumPrefix, d, J, f, b]
  have hWTV : weightedTrafficVar = 15 := by
    dsimp [weightedTrafficVar, Flow.FiniteSum.sumFin, Flow.FiniteSum.sumPrefix, d, A, f, b]
  have hP : P = 125 := by
    dsimp [P, prodFin, prodPrefix, A, f, b]
  have hSQ : sigmaQuadScaled = 1350 := by
    dsimp [sigmaQuadScaled, Q, otherProdFin, prodFin, prodPrefix,
      Flow.FiniteSum.sumFin, Flow.FiniteSum.sumPrefix, J, A, f, b]
  have hSQU : sigmaQuadUnscaled = 54 := by
    dsimp [sigmaQuadUnscaled, Flow.FiniteSum.sumFin, Flow.FiniteSum.sumPrefix, J, f, b]
  refine ⟨?_, by omega, hWC, hWTV, hP, hSQ, hTur, ?_, ?_⟩
  · intro e
    refine ⟨rfl, rfl, ?_, ?_⟩
    · dsimp [J, f, b]; decide
    · dsimp [f, b]; decide
  · rw [hP, hWC, hWTV, hSQ]; decide
  · rw [hWC, hWTV, hSQU]; decide

/-! ## Section 5: Adaptive Self-Rewriting Atlas (`@swap`) Thermodynamics -/

/-- Thermodynamic budget descriptor comparing a fixed atlas (`fixedPenalty` per step,
    zero chart swaps) against a self-rewriting `@swap` atlas (`adaptPenalty` per step plus
    `kSwap` discrete chart switches each paying irreversible switching entropy `sigmaSwap`). -/
structure SwapAtlasBudget where
  fixedPenalty : Int
  adaptPenalty : Int
  sigmaSwap    : Int
  horizon      : Nat
  kSwap        : Nat
  deriving DecidableEq, Repr

/-- Total cumulative distortion/entropy penalty under a frozen fixed atlas (`kSwap = 0`). -/
def SwapAtlasBudget.fixedTotalCost (b : SwapAtlasBudget) : Int :=
  b.fixedPenalty * (b.horizon : Int)

/-- Total cumulative penalty under an adaptive `@swap` atlas (`adaptPenalty * T + kSwap * sigmaSwap`). -/
def SwapAtlasBudget.adaptTotalCost (b : SwapAtlasBudget) : Int :=
  b.adaptPenalty * (b.horizon : Int) + (b.kSwap : Int) * b.sigmaSwap

/-- **Theorem T17 (`schmitt_deadband_zero_chatter_swap_cost`)**:
    Composes `Flow.Bundle.stepSchmitt` and `Flow.Bundle.pure_2jet_trapped_in_false_vacuum`:
    inside the Schmitt hysteresis deadband `[zExit, zEnter)`, thermal fluctuations induce
    zero state flips (`stepSchmitt = active`, chatter switching cost `0 * sigmaSwap = 0`),
    whereas a fixed-sector geometric flow without `@swap` remains permanently trapped above
    the false vacuum floor `0 < L.vacuumFloor c0.sector ≤ energy L (iterGeo F t c0)`. -/
theorem schmitt_deadband_zero_chatter_swap_cost
    (L : Landscape) (F : LocalGeometricFlow) (c0 : Config)
    (hFalse : 0 < L.vacuumFloor c0.sector)
    (zExit zEnter snr : Nat) (active : Bool) (hGe : zExit ≤ snr) (hLt : snr < zEnter)
    (sigmaSwap : Int) (t : Nat) :
    stepSchmitt zExit zEnter snr active = active ∧
    (if (stepSchmitt zExit zEnter snr active != active) then sigmaSwap else 0) = 0 ∧
    L.vacuumFloor c0.sector ≤ energy L (iterGeo F t c0) ∧
    0 < energy L (iterGeo F t c0) := by
  have hStep : stepSchmitt zExit zEnter snr active = active :=
    schmitt_deadband_preserves_state zExit zEnter snr active hGe hLt
  have hCost : (if (stepSchmitt zExit zEnter snr active != active) then sigmaSwap else 0) = 0 := by
    rw [hStep]
    simp
  have hTrap := pure_2jet_trapped_in_false_vacuum L F c0 hFalse t
  exact ⟨hStep, hCost, hTrap.1, hTrap.2⟩

/-- **Theorem T18 (`adaptive_swap_atlas_iss_and_budget_separation`)**:
    Exact algebraic & ISS threshold separation between adaptive `@swap` atlas rewriting and
    fixed-atlas evolution:
      1. Exact iff budget advantage: `b.adaptTotalCost < b.fixedTotalCost ↔
         kSwap * sigmaSwap < (fixedPenalty - adaptPenalty) * horizon`.
      2. **(Adaptive Advantage + KYP ISS Basin Retention)**: When the switching budget clears
         `kSwap * sigmaSwap < (fixedPenalty - adaptPenalty) * horizon` AND the post-swap chart
         satisfies `eps ≤ (denRho - numRho) * B`, the adaptive atlas simultaneously preserves
         `V d ≤ denRho * B` at all depths `d` (`kyp_attractor_perturbation_stability`) and
         strictly beats the fixed atlas in total thermodynamic cost.
      3. **(Over-Switching / Chatter Breakdown)**: When excessive switching saturates or exceeds
         `(fixedPenalty - adaptPenalty) * horizon ≤ kSwap * sigmaSwap`, switching entropy erases
         all adaptive gains (`b.fixedTotalCost ≤ b.adaptTotalCost`). -/
theorem adaptive_swap_atlas_iss_and_budget_separation
    (b : SwapAtlasBudget)
    (numRho denRho eps B : Int) (hPos : 0 ≤ numRho) (hCon : numRho < denRho)
    (hEps : 0 ≤ eps) (hBasin : eps ≤ (denRho - numRho) * B)
    (V : Nat → Int) (hV0 : V 0 ≤ denRho * B)
    (hPert : ∀ k, denRho * V (k + 1) ≤ numRho * V k + denRho * eps) :
    (b.adaptTotalCost < b.fixedTotalCost ↔
      (b.kSwap : Int) * b.sigmaSwap < (b.fixedPenalty - b.adaptPenalty) * (b.horizon : Int)) ∧
    (((b.kSwap : Int) * b.sigmaSwap < (b.fixedPenalty - b.adaptPenalty) * (b.horizon : Int)) →
      b.adaptTotalCost < b.fixedTotalCost ∧ (∀ d : Nat, V d ≤ denRho * B)) ∧
    (((b.fixedPenalty - b.adaptPenalty) * (b.horizon : Int) ≤ (b.kSwap : Int) * b.sigmaSwap) →
      b.fixedTotalCost ≤ b.adaptTotalCost) := by
  have hDiff : b.fixedTotalCost - b.adaptTotalCost =
      (b.fixedPenalty - b.adaptPenalty) * (b.horizon : Int) - (b.kSwap : Int) * b.sigmaSwap := by
    unfold SwapAtlasBudget.fixedTotalCost SwapAtlasBudget.adaptTotalCost
    grind
  refine ⟨?_, ?_, ?_⟩
  · constructor <;> intro h <;> omega
  · intro hAdv
    exact ⟨by omega, kyp_attractor_perturbation_stability numRho denRho eps B
      hPos hCon hEps hBasin V hV0 hPert⟩
  · intro hChatter
    omega

/-- **Theorem T19 (`adaptive_swap_markov_tur_augmented_budget`)**:
    Augments `discrete_markov_tur_cauchy_schwarz` with an explicit non-negative `@swap`
    switching entropy reservoir `sigmaSwapScaled ≥ 0`:
      1. Weighted edge current squared remains bounded by
         `2 * P * weightedCurrent^2 ≤ weightedTrafficVar * (sigmaQuadScaled + sigmaSwapScaled)`
         (reducing identically to `discrete_markov_tur_cauchy_schwarz` at `sigmaSwapScaled = 0`).
      2. Concrete 3-way witness separating Fixed Atlas (`cost = 1000`), Schmitt `@swap`
         (`kSwap = 2, sigmaSwap = 20 -> cost = 240 < 1000`), and Ungated Chatter
         (`kSwap = 45 -> cost = 1100 > 1000`). -/
theorem adaptive_swap_markov_tur_augmented_budget
    (nE : Nat) (f b d : Fin nE → Int)
    (hTraffic : ∀ e : Fin nE, 0 < f e + b e)
    (sigmaSwapScaled : Int) (hSwapNonneg : 0 ≤ sigmaSwapScaled) :
    let A : Fin nE → Int := fun e => f e + b e
    let J : Fin nE → Int := fun e => f e - b e
    let P : Int := prodFin nE A
    let Q : Fin nE → Int := fun e => otherProdFin nE A e
    let weightedCurrent : Int := Flow.FiniteSum.sumFin nE (fun e => d e * J e)
    let weightedTrafficVar : Int := Flow.FiniteSum.sumFin nE (fun e => d e * d e * A e)
    let sigmaQuadScaled : Int := Flow.FiniteSum.sumFin nE (fun e => 2 * (J e * J e) * Q e)
    let bFixed : SwapAtlasBudget :=
      { fixedPenalty := 10, adaptPenalty := 2, sigmaSwap := 20, horizon := 100, kSwap := 0 }
    let bSchmitt : SwapAtlasBudget :=
      { fixedPenalty := 10, adaptPenalty := 2, sigmaSwap := 20, horizon := 100, kSwap := 2 }
    let bChatter : SwapAtlasBudget :=
      { fixedPenalty := 10, adaptPenalty := 2, sigmaSwap := 20, horizon := 100, kSwap := 45 }
    0 ≤ weightedTrafficVar ∧
    2 * P * (weightedCurrent * weightedCurrent) ≤
      weightedTrafficVar * (sigmaQuadScaled + sigmaSwapScaled) ∧
    bSchmitt.adaptTotalCost = 240 ∧
    bFixed.fixedTotalCost = 1000 ∧
    bChatter.adaptTotalCost = 1100 ∧
    bSchmitt.adaptTotalCost < bFixed.fixedTotalCost ∧
    bFixed.fixedTotalCost < bChatter.adaptTotalCost := by
  intro A J P Q weightedCurrent weightedTrafficVar sigmaQuadScaled bFixed bSchmitt bChatter
  have hWtvNonneg : 0 ≤ weightedTrafficVar :=
    Flow.FiniteSum.sumFin_nonneg nE (fun e => d e * d e * A e)
      (fun e => Int.mul_nonneg (Flow.FiniteSum.int_sq_nonneg (d e)) (by dsimp [A]; have := hTraffic e; omega))
  have hTur := discrete_markov_tur_cauchy_schwarz nE f b d hTraffic
  obtain ⟨_, _, _, hTurBound, _⟩ := hTur
  have hMon : weightedTrafficVar * sigmaQuadScaled ≤
      weightedTrafficVar * (sigmaQuadScaled + sigmaSwapScaled) := by
    apply Int.mul_le_mul_of_nonneg_left _ hWtvNonneg
    omega
  refine ⟨hWtvNonneg, Int.le_trans hTurBound hMon, ?_, ?_, ?_, ?_, ?_⟩ <;>
    simp [bSchmitt, bFixed, bChatter, SwapAtlasBudget.adaptTotalCost, SwapAtlasBudget.fixedTotalCost]

end Ele.ThermodynamicOrder
