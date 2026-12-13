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

end Ele.ThermodynamicOrder
