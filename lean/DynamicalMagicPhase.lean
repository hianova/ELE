/-
  DynamicalMagicPhase — Driven-Dissipative Steady States, Entanglement-Accelerated Collapse,
  Interaction-Induced Magic Phase Transitions & Remote-Monitoring Thresholds (`Theorems M1–M4`)
  ================================================================================================
  Pure-`Init` Lean 4.36.0 (`zero Mathlib`, `zero sorry`, `zero axiom`, `zero native_decide`,
  `zero set_option`, `-DwarningAsError=true` clean) extending `EleOpenSystem` (`OpenSystemDecoherence`)
  to dynamical multi-step and 2-qutrit interactive open quantum systems:
    - Theorem M1 (Driven-Dissipative Steady-State Magic Phase Boundary):
      Fixed point `ρ_∞ = (1 - η) D_p(ρ_∞) + η |ψ⟩⟨ψ|` reduces identically to `D_{p_eff}(|ψ⟩⟨ψ|)`,
      yielding exact critical injection thresholds `η_c^S(p) = p / (3 + p)` (Strange `|S⟩`) vs.
      `η_c^N(p) = 2p / (3 + 2p)` (Norrell `|N⟩`), and strict equal-mana separation window;
    - Theorem M2 (Entanglement-Accelerated Magic Collapse `17 p^2 - 39 p d + 18 d^2 = 0`):
      Although Clifford `CSUM` preserves closed-system mana, under local depolarizing noise
      `D_p^{⊗ 2}` the entangled state `CSUM(|S⟩⊗|S⟩)` classicalizes strictly earlier (`p* ≈ 0.6402`)
      than separable `|S⟩⊗|S⟩` (`p* = 3/4`), separated cleanly at `p/d = 2/3`;
    - Theorem M3 (Interaction-Induced Magic Phase Transition `3 p^2 - 7 p d + 3 d^2 = 0`):
      Starting from 100% classical stabilizer `|+⟩⊗|+⟩`, exact `ℤ[ω]` non-Clifford 2-qutrit
      gates `CP_ω` and `NL_cubic` generate genuine 2-qutrit magic that undergoes a sharp algebraic
      transition into classical simulability at `3 p^2 - 7 p d + 3 d^2 = 0` (`p* = (7 - √13)/6`);
    - Theorem M4 (Remote-Monitoring Measurement-Induced Magic Transition):
      On locally-classical entangled states `CSUM(|S⟩⊗|0⟩)` and `CSUM(|N⟩⊗|0⟩)`, partial
      Z-basis monitoring of ancilla `B` keeps Strange immortal for all `γ < 1` (`λ > 0`) while
      driving Norrell across a sharp measurement-induced classicalization transition at `γ_c = 3/4`.
-/
import OpenSystemDecoherence

namespace EleDynamicalMagic

open Qua.WignerMagicTheory
open Qua.HolographicMagicTheory
open EleOpenSystem

/-! ## Section 0: Pure-Init Helpers & Exact 2-Qutrit 81-Point Wigner Algebra -/

private theorem int_sq_nonneg_dm (z : Int) : 0 ≤ z * z := by
  rcases Int.le_total 0 z with hz | hz
  · exact Int.mul_nonneg hz hz
  · have hn : 0 ≤ -z := Int.neg_nonneg_of_nonpos hz
    rw [← Int.neg_mul_neg z z]
    exact Int.mul_nonneg hn hn

private theorem fin3_cases (x : Fin 3) : x = 0 ∨ x = 1 ∨ x = 2 := by
  rcases x with ⟨v, hv⟩
  match v, hv with
  | 0, _ => exact Or.inl rfl
  | 1, _ => exact Or.inr (Or.inl rfl)
  | 2, _ => exact Or.inr (Or.inr rfl)

abbrev Qutrit2 := Fin 3 → Fin 3 → EInt

def sum3E (f : Fin 3 → EInt) : EInt :=
  EInt.add (EInt.add (f 0) (f 1)) (f 2)

def prod2 (u v : Vec3) : Qutrit2 :=
  fun a b => EInt.mul (Vec3.get u a) (Vec3.get v b)

def csum2 (ψ : Qutrit2) : Qutrit2 :=
  fun a b =>
    match b.val with
    | 0 => ψ a ⟨(0 + 3 - a.val) % 3, Nat.mod_lt _ (by omega)⟩
    | 1 => ψ a ⟨(1 + 3 - a.val) % 3, Nat.mod_lt _ (by omega)⟩
    | _ => ψ a ⟨(2 + 3 - a.val) % 3, Nat.mod_lt _ (by omega)⟩

def cpOmega2 (ψ : Qutrit2) : Qutrit2 :=
  fun a b => if a == 2 && b == 2 then EInt.mul EInt.omega (ψ a b) else ψ a b

def nlCubic2 (ψ : Qutrit2) : Qutrit2 :=
  fun a b => EInt.mul (EInt.omegaPow (a.val * a.val * b.val)) (ψ a b)

def plusVec : Vec3 :=
  Vec3.mkFn fun _ => EInt.one

def ket0Vec : Vec3 :=
  Vec3.mkFn fun i => if i.val == 0 then EInt.one else EInt.zero

def rhoMarginalA (ψ : Qutrit2) : Mat3 :=
  Mat3.mkFn fun i j => sum3E fun k => EInt.mul (ψ i k) (EInt.conj (ψ j k))

def rhoMarginalB (ψ : Qutrit2) : Mat3 :=
  Mat3.mkFn fun i j => sum3E fun k => EInt.mul (ψ k i) (EInt.conj (ψ k j))

def traceMargA (ψ : Qutrit2) (q p : Fin 3) : Int :=
  (Mat3.trace (Mat3.mul (phasePoint q p) (rhoMarginalA ψ))).a

def traceMargB (ψ : Qutrit2) (q p : Fin 3) : Int :=
  (Mat3.trace (Mat3.mul (phasePoint q p) (rhoMarginalB ψ))).a

def traceJoint2 (ψ : Qutrit2) (q1 p1 q2 p2 : Fin 3) : Int :=
  let A1 := phasePoint q1 p1
  let A2 := phasePoint q2 p2
  let app (i1 i2 : Fin 3) : EInt :=
    sum3E fun j1 => sum3E fun j2 =>
      EInt.mul (EInt.mul (Mat3.get A1 i1 j1) (Mat3.get A2 i2 j2)) (ψ j1 j2)
  (sum3E fun i1 => sum3E fun i2 => EInt.mul (EInt.conj (ψ i1 i2)) (app i1 i2)).a

/-- Exact numerator `81 * D * W_{D_{p/d}^{⊗ 2}(|ψ⟩⟨ψ|)}(q1,p1,q2,p2)` over integers. -/
def depol2WignerNum (ψ : Qutrit2) (D p d : Int) (q1 p1 q2 p2 : Fin 3) : Int :=
  let tAB := traceJoint2 ψ q1 p1 q2 p2
  let tA := traceMargA ψ q1 p1
  let tB := traceMargB ψ q2 p2
  let dmP := d - p
  9 * tAB * (dmP * dmP) + 3 * (tA + tB) * p * dmP + D * (p * p)

def Wigner2Nonneg (W : Fin 3 → Fin 3 → Fin 3 → Fin 3 → Int) : Prop :=
  ∀ q1 p1 q2 p2 : Fin 3, 0 ≤ W q1 p1 q2 p2

def monitorBWignerD (ψ : Qutrit2) (q1 p1 q2 p2 : Fin 3) : Int :=
  let A1 := phasePoint q1 p1
  let A2 := phasePoint q2 p2
  let val : EInt :=
    sum3E fun i1 => sum3E fun i2 => sum3E fun j1 =>
      EInt.mul (EInt.mul (Mat3.get A1 j1 i1) (Mat3.get A2 i2 i2))
               (EInt.mul (ψ i1 i2) (EInt.conj (ψ j1 i2)))
  val.a

def monitorBWignerLam (ψ : Qutrit2) (q1 p1 q2 p2 : Fin 3) : Int :=
  let A1 := phasePoint q1 p1
  let A2 := phasePoint q2 p2
  let val : EInt :=
    sum3E fun i1 => sum3E fun i2 => sum3E fun j1 => sum3E fun j2 =>
      if i2 == j2 then EInt.zero
      else EInt.mul (EInt.mul (Mat3.get A1 j1 i1) (Mat3.get A2 j2 i2))
                    (EInt.mul (ψ i1 i2) (EInt.conj (ψ j1 j2)))
  val.a

/-- Exact numerator `9 * D * W_{Z_B^{lam/d}(|ψ⟩⟨ψ|)}` under remote Z-monitoring of ancilla B. -/
def monitorBWignerNum (ψ : Qutrit2) (lam d : Int) (q1 p1 q2 p2 : Fin 3) : Int :=
  d * monitorBWignerD ψ q1 p1 q2 p2 + lam * monitorBWignerLam ψ q1 p1 q2 p2

def allFin81 (P : Fin 3 → Fin 3 → Fin 3 → Fin 3 → Bool) : Bool :=
  allFin3 fun q1 => allFin3 fun p1 => allFin3 fun q2 => allFin3 fun p2 => P q1 p1 q2 p2

private theorem allFin81_sound (P : Fin 3 → Fin 3 → Fin 3 → Fin 3 → Bool)
    (h : allFin81 P = true) :
    ∀ q1 p1 q2 p2 : Fin 3, P q1 p1 q2 p2 = true := by
  intro q1 p1 q2 p2
  have h1 := allFin3_sound _ h q1
  have h2 := allFin3_sound _ h1 p1
  have h3 := allFin3_sound _ h2 q2
  exact allFin3_sound _ h3 p2

/-! ## Section 1: Driven-Dissipative Steady-State Phase Boundary (Theorem M1) -/

/-- Theorem M1A (Driven-Dissipative Fixed-Point Reduction for Strange `|S⟩`):
    Steady state of alternating depolarizing noise `D_{p/d}` and magic injection `η/d` equals
    `D_{p_eff}(|S⟩⟨S|)` with `p_eff = (d - η) p / (η d + (d - η) p)`. Thus it enters the
    classical Wigner-nonnegative polytope iff `(3 d + p) η ≤ p d` (`η_c^S = p / (3 + p)`). -/
theorem driven_steady_strange_phase_boundary (p η d : Int)
    (hd : 0 < d) (hp0 : 0 ≤ p) (_hpd : p ≤ d) (hη0 : 0 ≤ η) (hηd : η ≤ d)
    (hLive : 0 < η * d + (d - η) * p) :
    let pEffNum := (d - η) * p
    let pEffDen := η * d + (d - η) * p
    WignerNonneg (depolarizeDensity pEffNum pEffDen hLive strangeDensity) ↔
      (3 * d + p) * η ≤ p * d := by
  intro pEffNum pEffDen
  have hpEff0 : 0 ≤ pEffNum := Int.mul_nonneg (by omega) hp0
  have hpEffLe : pEffNum ≤ pEffDen := by
    have hηdNN : 0 ≤ η * d := Int.mul_nonneg hη0 (by omega)
    dsimp only [pEffNum, pEffDen]
    omega
  have hTh := (strange_depolarize_exact_threshold pEffNum pEffDen hLive hpEff0 hpEffLe).2
  have hArith : 3 * pEffDen ≤ 4 * pEffNum ↔ (3 * d + p) * η ≤ p * d := by
    dsimp only [pEffNum, pEffDen]
    have hEq : 4 * ((d - η) * p) - 3 * (η * d + (d - η) * p) = p * d - (3 * d + p) * η := by
      grind
    omega
  exact Iff.trans hTh hArith

/-- Theorem M1B (Driven-Dissipative Fixed-Point Reduction for Norrell `|N⟩`):
    For equal-mana Norrell state `|N⟩`, steady state becomes classical iff
    `(3 d + 2 p) η ≤ 2 p d` (`η_c^N = 2p / (3 + 2p)`). -/
theorem driven_steady_norrell_phase_boundary (p η d : Int)
    (hd : 0 < d) (hp0 : 0 ≤ p) (_hpd : p ≤ d) (hη0 : 0 ≤ η) (hηd : η ≤ d)
    (hLive : 0 < η * d + (d - η) * p) :
    let pEffNum := (d - η) * p
    let pEffDen := η * d + (d - η) * p
    WignerNonneg (depolarizeDensity pEffNum pEffDen hLive norrellDensity) ↔
      (3 * d + 2 * p) * η ≤ 2 * p * d := by
  intro pEffNum pEffDen
  have hpEff0 : 0 ≤ pEffNum := Int.mul_nonneg (by omega) hp0
  have hpEffLe : pEffNum ≤ pEffDen := by
    have hηdNN : 0 ≤ η * d := Int.mul_nonneg hη0 (by omega)
    dsimp only [pEffNum, pEffDen]
    omega
  have hTh := (norrell_depolarize_exact_threshold pEffNum pEffDen hLive hpEff0 hpEffLe).2
  have hArith : 3 * pEffDen ≤ 5 * pEffNum ↔ (3 * d + 2 * p) * η ≤ 2 * p * d := by
    dsimp only [pEffNum, pEffDen]
    have hEq : 5 * ((d - η) * p) - 3 * (η * d + (d - η) * p) = 2 * p * d - (3 * d + 2 * p) * η := by
      grind
    omega
  exact Iff.trans hTh hArith

/-- Theorem M1C (Driven-Dissipative Equal-Mana Phase Separation Window):
    At reset noise `p = d` and injection rate `η/d = 1/3` (`p = 3, η = 1, d = 3`), Strange `|S⟩`
    sustains steady-state quantum magic while Norrell `|N⟩` collapses completely into `WignerNonneg`. -/
theorem driven_steady_separates_strange_norrell :
    let p : Int := 3
    let η : Int := 1
    let d : Int := 3
    let hLive : 0 < η * d + (d - η) * p := by omega
    ¬ WignerNonneg (depolarizeDensity ((d - η) * p) (η * d + (d - η) * p) hLive strangeDensity) ∧
      WignerNonneg (depolarizeDensity ((d - η) * p) (η * d + (d - η) * p) hLive norrellDensity) := by
  intro p η d hLive
  have hS := driven_steady_strange_phase_boundary p η d (by omega) (by omega) (by omega) (by omega) (by omega) hLive
  have hN := driven_steady_norrell_phase_boundary p η d (by omega) (by omega) (by omega) (by omega) (by omega) hLive
  refine ⟨?_, ?_⟩
  · intro hW
    have hLe := hS.mp hW
    omega
  · exact hN.mpr (by omega)

/-! ## Section 2: Entanglement-Accelerated Magic Collapse (Theorem M2) -/

def csumSS : Qutrit2 := csum2 (prod2 strangeState.vec strangeState.vec)
def prodSS : Qutrit2 := prod2 strangeState.vec strangeState.vec

private theorem csumSS_t0010 :
    traceJoint2 csumSS 0 0 1 0 = -2 ∧
    traceMargA csumSS 0 0 + traceMargB csumSS 1 0 = 1 := by
  decide

private theorem csumSS_coeffs_all :
    allFin81 (fun q1 p1 q2 p2 =>
      let tAB := traceJoint2 csumSS q1 p1 q2 p2
      let s := traceMargA csumSS q1 p1 + traceMargB csumSS q2 p2
      let A := 9 * tAB - 3 * s + 4
      let B := -18 * tAB + 3 * s
      let C := 9 * tAB
      (A == -17 && (B == 39 && C == -18)) ||
      (A == 1 && (B == -6 && C == 9)) ||
      (A == 10 && (B == -15 && C == 9)) ||
      (A == 19 && (B == -24 && C == 9)) ||
      (A == 28 && (B == -60 && C == 36))) = true := by
  decide

theorem depol2WignerNum_expand (ψ : Qutrit2) (D p d : Int) (q1 p1 q2 p2 : Fin 3) :
    let tAB := traceJoint2 ψ q1 p1 q2 p2
    let s := traceMargA ψ q1 p1 + traceMargB ψ q2 p2
    let A := 9 * tAB - 3 * s + D
    let B := -18 * tAB + 3 * s
    let C := 9 * tAB
    depol2WignerNum ψ D p d q1 p1 q2 p2 = A * (p * p) + B * (p * d) + C * (d * d) := by
  unfold depol2WignerNum
  grind

/-- Theorem M2A (Entanglement-Accelerated Magic Collapse Threshold `17 p^2 - 39 p d + 18 d^2 = 0`):
    Under local noise `D_{p/d}^{⊗ 2}`, `CSUM(|S⟩⊗|S⟩)` enters `Wigner2Nonneg` over all 81 points
    if and only if `17 p^2 - 39 p d + 18 d^2 ≤ 0` (`p* = (39 - 3√33)/34 ≈ 0.6402 < 3/4`). -/
theorem csumSS_depol2_exact_threshold (p d : Int) (_hd : 0 < d) (hp0 : 0 ≤ p) (hpd : p ≤ d) :
    Wigner2Nonneg (depol2WignerNum csumSS 4 p d) ↔
      17 * (p * p) - 39 * (p * d) + 18 * (d * d) ≤ 0 := by
  have hPt0 : depol2WignerNum csumSS 4 p d 0 0 1 0 =
      -(17 * (p * p) - 39 * (p * d) + 18 * (d * d)) := by
    rw [depol2WignerNum_expand csumSS 4 p d 0 0 1 0]
    have ht := csumSS_t0010.1
    have hs := csumSS_t0010.2
    rw [ht, hs]
    grind
  constructor
  · intro hnn
    have h0 := hnn 0 0 1 0
    rw [hPt0] at h0
    omega
  · intro hCrit q1 p1 q2 p2
    rw [depol2WignerNum_expand]
    have hAll := allFin81_sound _ csumSS_coeffs_all q1 p1 q2 p2
    have hdm : 0 ≤ d - p := by omega
    have hdm2 : 0 ≤ (d - p) * (d - p) := int_sq_nonneg_dm _
    have hdp : 0 ≤ p * (d - p) := Int.mul_nonneg hp0 hdm
    have hp2 : 0 ≤ p * p := Int.mul_nonneg hp0 hp0
    simp only [Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq] at hAll
    rcases hAll with ((((⟨hA, hB, hC⟩ | ⟨hA, hB, hC⟩) | ⟨hA, hB, hC⟩) | ⟨hA, hB, hC⟩) | ⟨hA, hB, hC⟩)
    · rw [hA, hB, hC]; omega
    · rw [hA, hB, hC]
      have hSq : 0 ≤ (3 * d - p) * (3 * d - p) := int_sq_nonneg_dm _
      have hId : 1 * (p * p) + (-6) * (p * d) + 9 * (d * d) = (3 * d - p) * (3 * d - p) := by grind
      rw [hId]; exact hSq
    · rw [hA, hB, hC]
      have hId : 10 * (p * p) + (-15) * (p * d) + 9 * (d * d) =
          9 * ((d - p) * (d - p)) + 3 * (p * (d - p)) + 4 * (p * p) := by grind
      rw [hId]; omega
    · rw [hA, hB, hC]
      have hSq : 0 ≤ (3 * d - 4 * p) * (3 * d - 4 * p) := int_sq_nonneg_dm _
      have hId : 19 * (p * p) + (-24) * (p * d) + 9 * (d * d) =
          (3 * d - 4 * p) * (3 * d - 4 * p) + 3 * (p * p) := by grind
      rw [hId]; omega
    · rw [hA, hB, hC]
      have hId : 28 * (p * p) + (-60) * (p * d) + 36 * (d * d) =
          36 * ((d - p) * (d - p)) + 12 * (p * (d - p)) + 4 * (p * p) := by grind
      rw [hId]; omega

private theorem prodSS_t0001 :
    traceJoint2 prodSS 0 0 0 1 = -2 ∧
    traceMargA prodSS 0 0 + traceMargB prodSS 0 1 = -2 := by
  decide

/-- Theorem M2B (Entanglement-Accelerated Separation at `p/d = 2/3`):
    At local depolarizing noise `p = 2, d = 3`, entangled `CSUM(|S⟩⊗|S⟩)` is 100% classical over
    all 81 phase points (`17·4 - 39·6 + 18·9 = -4 ≤ 0`), whereas unentangled `|S⟩⊗|S⟩` remains
    strictly negative (`depol2WignerNum = -14 < 0`) until `p/d = 3/4`. -/
theorem entanglement_accelerated_magic_collapse_witness :
    Wigner2Nonneg (depol2WignerNum csumSS 4 2 3) ∧
    depol2WignerNum prodSS 4 2 3 0 0 0 1 = -14 := by
  refine ⟨?_, ?_⟩
  · exact (csumSS_depol2_exact_threshold 2 3 (by omega) (by omega) (by omega)).mpr (by omega)
  · rw [depol2WignerNum_expand prodSS 4 2 3 0 0 0 1]
    have ht := prodSS_t0001.1
    have hs := prodSS_t0001.2
    rw [ht, hs]
    grind

/-! ## Section 3: Interaction-Induced Magic Phase Transition from Classical `|++⟩` (Theorem M3) -/

def plus2 : Qutrit2 := prod2 plusVec plusVec
def cpOmegaPlus : Qutrit2 := cpOmega2 plus2
def nlCubicPlus : Qutrit2 := nlCubic2 plus2

private theorem plus2_coeffs_all :
    allFin81 (fun q1 p1 q2 p2 =>
      decide (0 ≤ depol2WignerNum plus2 9 0 1 q1 p1 q2 p2)) = true := by
  decide

/-- Theorem M3A (`|+⟩⊗|+⟩` Is 100% Classical Stabilizer Baseline). -/
theorem plus2_is_classical :
    Wigner2Nonneg (depol2WignerNum plus2 9 0 1) := by
  intro q1 p1 q2 p2
  exact of_decide_eq_true (allFin81_sound _ plus2_coeffs_all q1 p1 q2 p2)

private theorem cpOmegaPlus_0102 :
    traceJoint2 cpOmegaPlus 0 1 0 2 = -3 ∧
    traceMargA cpOmegaPlus 0 1 + traceMargB cpOmegaPlus 0 2 = 3 := by
  decide

private theorem nlCubicPlus_1012 :
    traceJoint2 nlCubicPlus 1 0 1 2 = -3 ∧
    traceMargA nlCubicPlus 1 0 + traceMargB nlCubicPlus 1 2 = 3 := by
  decide

private theorem poly_magic_shared_bound (A B C p d : Int)
    (hp0 : 0 ≤ p) (hpd : p ≤ d) (hCrit : 3 * (p * p) - 7 * (p * d) + 3 * (d * d) ≤ 0)
    (hCase :
      (A = -36 ∧ B = 72 ∧ C = -27) ∨
      (A = -27 ∧ B = 63 ∧ C = -27) ∨
      (A = -18 ∧ B = 27 ∧ C = 0) ∨
      (A = -9 ∧ B = 18 ∧ C = 0) ∨
      (A = 0 ∧ B = -18 ∧ C = 27) ∨
      (A = 9 ∧ B = -27 ∧ C = 27) ∨
      (A = 9 ∧ B = 0 ∧ C = 0) ∨
      (A = 18 ∧ B = -63 ∧ C = 54) ∨
      (A = 27 ∧ B = -72 ∧ C = 54) ∨
      (A = 27 ∧ B = -45 ∧ C = 27) ∨
      (A = 36 ∧ B = -108 ∧ C = 81) ∨
      (A = 36 ∧ B = -54 ∧ C = 27) ∨
      (A = 54 ∧ B = -99 ∧ C = 54)) :
    0 ≤ A * (p * p) + B * (p * d) + C * (d * d) := by
  have hdm : 0 ≤ d - p := by omega
  have hdm2 : 0 ≤ (d - p) * (d - p) := int_sq_nonneg_dm _
  have hdp : 0 ≤ p * (d - p) := Int.mul_nonneg hp0 hdm
  have hp2 : 0 ≤ p * p := Int.mul_nonneg hp0 hp0
  rcases hCase with ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ |
    ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ |
    ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ |
    ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩
  · have hId : (-36) * (p * p) + 72 * (p * d) + (-27) * (d * d) =
        (-9) * (3 * (p * p) - 7 * (p * d) + 3 * (d * d)) + 9 * (p * (d - p)) := by grind
    rw [hId]; omega
  · have hId : (-27) * (p * p) + 63 * (p * d) + (-27) * (d * d) =
        (-9) * (3 * (p * p) - 7 * (p * d) + 3 * (d * d)) := by grind
    rw [hId]; omega
  · have hId : (-18) * (p * p) + 27 * (p * d) + 0 * (d * d) =
        18 * (p * (d - p)) + 9 * (p * d) := by grind
    have hpdPos : 0 ≤ p * d := Int.mul_nonneg hp0 (by omega)
    rw [hId]; omega
  · have hId : (-9) * (p * p) + 18 * (p * d) + 0 * (d * d) =
        9 * (p * (d - p)) + 9 * (p * d) := by grind
    have hpdPos : 0 ≤ p * d := Int.mul_nonneg hp0 (by omega)
    rw [hId]; omega
  · have hId : 0 * (p * p) + (-18) * (p * d) + 27 * (d * d) =
        27 * ((d - p) * (d - p)) + 36 * (p * (d - p)) + 9 * (p * p) := by grind
    rw [hId]; omega
  · have hId : 9 * (p * p) + (-27) * (p * d) + 27 * (d * d) =
        27 * ((d - p) * (d - p)) + 27 * (p * (d - p)) + 9 * (p * p) := by grind
    rw [hId]; omega
  · have hId : 9 * (p * p) + 0 * (p * d) + 0 * (d * d) = 9 * (p * p) := by grind
    rw [hId]; omega
  · have hFact : 18 * (p * p) + (-63) * (p * d) + 54 * (d * d) =
        9 * ((2 * d - p) * (3 * d - 2 * p)) := by grind
    rw [hFact]
    exact Int.mul_nonneg (by omega) (Int.mul_nonneg (by omega) (by omega))
  · have hFact : 27 * (p * p) + (-72) * (p * d) + 54 * (d * d) =
        27 * ((d - p) * (d - p)) + 9 * (d * (3 * d - 2 * p)) := by grind
    have hD : 0 ≤ d * (3 * d - 2 * p) := Int.mul_nonneg (by omega) (by omega)
    rw [hFact]; omega
  · have hFact : 27 * (p * p) + (-45) * (p * d) + 27 * (d * d) =
        27 * ((d - p) * (d - p)) + 9 * (p * (d - p)) + 9 * (p * p) := by grind
    rw [hFact]; omega
  · have hSq : 0 ≤ (3 * d - 2 * p) * (3 * d - 2 * p) := int_sq_nonneg_dm _
    have hFact : 36 * (p * p) + (-108) * (p * d) + 81 * (d * d) =
        9 * ((3 * d - 2 * p) * (3 * d - 2 * p)) := by grind
    rw [hFact]; omega
  · have hFact : 36 * (p * p) + (-54) * (p * d) + 27 * (d * d) =
        27 * ((d - p) * (d - p)) + 9 * (p * p) := by grind
    rw [hFact]; omega
  · have hFact : 54 * (p * p) + (-99) * (p * d) + 54 * (d * d) =
        54 * ((d - p) * (d - p)) + 9 * (p * (d - p)) + 9 * (p * p) := by grind
    rw [hFact]; omega

private def isSharedMagicTriple (A B C : Int) : Bool :=
  (A == -36 && (B == 72 && C == -27)) ||
  (A == -27 && (B == 63 && C == -27)) ||
  (A == -18 && (B == 27 && C == 0)) ||
  (A == -9 && (B == 18 && C == 0)) ||
  (A == 0 && (B == -18 && C == 27)) ||
  (A == 9 && (B == -27 && C == 27)) ||
  (A == 9 && (B == 0 && C == 0)) ||
  (A == 18 && (B == -63 && C == 54)) ||
  (A == 27 && (B == -72 && C == 54)) ||
  (A == 27 && (B == -45 && C == 27)) ||
  (A == 36 && (B == -108 && C == 81)) ||
  (A == 36 && (B == -54 && C == 27)) ||
  (A == 54 && (B == -99 && C == 54))

private theorem isSharedMagicTriple_sound {A B C : Int} (h : isSharedMagicTriple A B C = true) :
    (A = -36 ∧ B = 72 ∧ C = -27) ∨
    (A = -27 ∧ B = 63 ∧ C = -27) ∨
    (A = -18 ∧ B = 27 ∧ C = 0) ∨
    (A = -9 ∧ B = 18 ∧ C = 0) ∨
    (A = 0 ∧ B = -18 ∧ C = 27) ∨
    (A = 9 ∧ B = -27 ∧ C = 27) ∨
    (A = 9 ∧ B = 0 ∧ C = 0) ∨
    (A = 18 ∧ B = -63 ∧ C = 54) ∨
    (A = 27 ∧ B = -72 ∧ C = 54) ∨
    (A = 27 ∧ B = -45 ∧ C = 27) ∨
    (A = 36 ∧ B = -108 ∧ C = 81) ∨
    (A = 36 ∧ B = -54 ∧ C = 27) ∨
    (A = 54 ∧ B = -99 ∧ C = 54) := by
  unfold isSharedMagicTriple at h
  simp only [Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq] at h
  rcases h with ((((((((((((h1 | h2) | h3) | h4) | h5) | h6) | h7) | h8) | h9) | h10) | h11) | h12) | h13)
  · exact Or.inl h1
  · exact Or.inr (Or.inl h2)
  · exact Or.inr (Or.inr (Or.inl h3))
  · exact Or.inr (Or.inr (Or.inr (Or.inl h4)))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inl h5))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl h6)))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl h7))))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl h8)))))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl h9))))))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl h10)))))))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl h11))))))))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl h12)))))))))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr h13)))))))))))

private theorem cpOmegaPlus_coeffs_all :
    allFin81 (fun q1 p1 q2 p2 =>
      let tAB := traceJoint2 cpOmegaPlus q1 p1 q2 p2
      let s := traceMargA cpOmegaPlus q1 p1 + traceMargB cpOmegaPlus q2 p2
      isSharedMagicTriple (9 * tAB - 3 * s + 9) (-18 * tAB + 3 * s) (9 * tAB)) = true := by
  decide

private theorem nlCubicPlus_coeffs_all :
    allFin81 (fun q1 p1 q2 p2 =>
      let tAB := traceJoint2 nlCubicPlus q1 p1 q2 p2
      let s := traceMargA nlCubicPlus q1 p1 + traceMargB nlCubicPlus q2 p2
      isSharedMagicTriple (9 * tAB - 3 * s + 9) (-18 * tAB + 3 * s) (9 * tAB)) = true := by
  decide

/-- Theorem M3B (Interaction-Induced Magic Phase Transition `3 p^2 - 7 p d + 3 d^2 = 0` for `CP_ω(|++⟩)`
    and `NL_cubic(|++⟩)`): Starting from classical `|+⟩⊗|+⟩`, exact `ℤ[ω]` non-Clifford 2-qutrit
    interactions create magic that becomes classical under `D_{p/d}^{⊗ 2}` iff `3 p^2 - 7 p d + 3 d^2 ≤ 0`. -/
theorem cpOmega_depol2_exact_threshold (p d : Int) (_hd : 0 < d) (hp0 : 0 ≤ p) (hpd : p ≤ d) :
    Wigner2Nonneg (depol2WignerNum cpOmegaPlus 9 p d) ↔
      3 * (p * p) - 7 * (p * d) + 3 * (d * d) ≤ 0 := by
  have hPt : depol2WignerNum cpOmegaPlus 9 p d 0 1 0 2 =
      (-9) * (3 * (p * p) - 7 * (p * d) + 3 * (d * d)) := by
    rw [depol2WignerNum_expand cpOmegaPlus 9 p d 0 1 0 2, cpOmegaPlus_0102.1, cpOmegaPlus_0102.2]
    grind
  constructor
  · intro hnn
    have h0 := hnn 0 1 0 2
    rw [hPt] at h0
    omega
  · intro hCrit q1 p1 q2 p2
    rw [depol2WignerNum_expand]
    have hAll := isSharedMagicTriple_sound (allFin81_sound _ cpOmegaPlus_coeffs_all q1 p1 q2 p2)
    exact poly_magic_shared_bound _ _ _ p d hp0 hpd hCrit hAll

theorem nlCubic_depol2_exact_threshold (p d : Int) (_hd : 0 < d) (hp0 : 0 ≤ p) (hpd : p ≤ d) :
    Wigner2Nonneg (depol2WignerNum nlCubicPlus 9 p d) ↔
      3 * (p * p) - 7 * (p * d) + 3 * (d * d) ≤ 0 := by
  have hPt : depol2WignerNum nlCubicPlus 9 p d 1 0 1 2 =
      (-9) * (3 * (p * p) - 7 * (p * d) + 3 * (d * d)) := by
    rw [depol2WignerNum_expand nlCubicPlus 9 p d 1 0 1 2, nlCubicPlus_1012.1, nlCubicPlus_1012.2]
    grind
  constructor
  · intro hnn
    have h0 := hnn 1 0 1 2
    rw [hPt] at h0
    omega
  · intro hCrit q1 p1 q2 p2
    rw [depol2WignerNum_expand]
    have hAll := isSharedMagicTriple_sound (allFin81_sound _ nlCubicPlus_coeffs_all q1 p1 q2 p2)
    exact poly_magic_shared_bound _ _ _ p d hp0 hpd hCrit hAll

/-- Theorem M3C (Quantum vs. Classical Interaction Phase Witnesses): At `p/d = 1/2`,
    both `CP_ω(|++⟩)` and `NL_cubic(|++⟩)` sit strictly in the quantum magic phase
    (`3·1 - 7·2 + 3·4 = 1 > 0`); at `p/d = 3/5`, all 81 points collapse into classical `Wigner2Nonneg`. -/
theorem interaction_magic_phase_witness :
    ¬ Wigner2Nonneg (depol2WignerNum cpOmegaPlus 9 1 2) ∧
    Wigner2Nonneg (depol2WignerNum cpOmegaPlus 9 3 5) ∧
    ¬ Wigner2Nonneg (depol2WignerNum nlCubicPlus 9 1 2) ∧
    Wigner2Nonneg (depol2WignerNum nlCubicPlus 9 3 5) := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro h
    have hc := (cpOmega_depol2_exact_threshold 1 2 (by omega) (by omega) (by omega)).mp h
    omega
  · exact (cpOmega_depol2_exact_threshold 3 5 (by omega) (by omega) (by omega)).mpr (by omega)
  · intro h
    have hc := (nlCubic_depol2_exact_threshold 1 2 (by omega) (by omega) (by omega)).mp h
    omega
  · exact (nlCubic_depol2_exact_threshold 3 5 (by omega) (by omega) (by omega)).mpr (by omega)

/-! ## Section 4: Remote-Monitoring Measurement-Induced Magic Transition (Theorem M4) -/

def csumS0 : Qutrit2 := csum2 (prod2 strangeState.vec ket0Vec)
def csumN0 : Qutrit2 := csum2 (prod2 norrellState.vec ket0Vec)

private theorem csumS0_0000 :
    monitorBWignerD csumS0 0 0 0 0 = 0 ∧ monitorBWignerLam csumS0 0 0 0 0 = -2 := by
  decide

private theorem csumN0_0000 :
    monitorBWignerD csumN0 0 0 0 0 = 1 ∧ monitorBWignerLam csumN0 0 0 0 0 = -4 := by
  decide

private theorem csumN0_coeffs_all :
    allFin81 (fun q1 p1 q2 p2 =>
      let cd := monitorBWignerD csumN0 q1 p1 q2 p2
      let cl := monitorBWignerLam csumN0 q1 p1 q2 p2
      (cd == 0 && cl == 0) ||
      (cd == 1 && cl == -4) ||
      (cd == 1 && cl == 2) ||
      (cd == 4 && cl == -1) ||
      (cd == 4 && cl == 2)) = true := by
  decide

private theorem csumS0_marg_classical_all :
    allFin3 (fun q => allFin3 fun p =>
      decide (0 ≤ traceMargA csumS0 q p) && decide (0 ≤ traceMargB csumS0 q p)) = true := by
  decide

private theorem csumN0_marg_classical_all :
    allFin3 (fun q => allFin3 fun p =>
      decide (0 ≤ traceMargA csumN0 q p) && decide (0 ≤ traceMargB csumN0 q p)) = true := by
  decide

/-- Theorem M4A (Locally Classical Marginals + Immortal Strange Remote-Monitoring Magic):
    Both `CSUM(|S⟩⊗|0⟩)` and `CSUM(|N⟩⊗|0⟩)` appear 100% classical on every single-qutrit
    marginal `ρ_A, ρ_B`, yet under any partial ancilla-`B` monitoring (`0 < λ ≤ d`, `γ = 1 - λ/d < 1`),
    `CSUM(|S⟩⊗|0⟩)` stays strictly nonclassical (`monitorBWignerNum = -2 λ < 0`). -/
theorem csumS0_remote_monitor_immortal (lam d : Int) (_hd : 0 < d) (hPos : 0 < lam) :
    (∀ q p : Fin 3, 0 ≤ traceMargA csumS0 q p ∧ 0 ≤ traceMargB csumS0 q p) ∧
    monitorBWignerNum csumS0 lam d 0 0 0 0 = -(2 * lam) ∧
    monitorBWignerNum csumS0 lam d 0 0 0 0 < 0 := by
  refine ⟨?_, ?_, ?_⟩
  · intro q p
    have h := allFin3_sound _ (allFin3_sound _ csumS0_marg_classical_all q) p
    simp only [Bool.and_eq_true, decide_eq_true_eq] at h
    exact h
  · unfold monitorBWignerNum
    rw [csumS0_0000.1, csumS0_0000.2]
    grind
  · unfold monitorBWignerNum
    rw [csumS0_0000.1, csumS0_0000.2]
    omega

/-- Theorem M4B (Measurement-Induced Classicalization Transition at `γ_c = 3/4` on `CSUM(|N⟩⊗|0⟩)`):
    Under remote Z-basis monitoring of ancilla `B`, `CSUM(|N⟩⊗|0⟩)` collapses from quantum magic
    into `Wigner2Nonneg` if and only if `4 λ ≤ d` (critical monitoring rate `γ_c = 1 - 1/4 = 3/4`). -/
theorem csumN0_remote_monitor_exact_threshold (lam d : Int) (_hd : 0 < d)
    (h0 : 0 ≤ lam) (_hld : lam ≤ d) :
    (∀ q p : Fin 3, 0 ≤ traceMargA csumN0 q p ∧ 0 ≤ traceMargB csumN0 q p) ∧
    monitorBWignerNum csumN0 lam d 0 0 0 0 = d - 4 * lam ∧
    (Wigner2Nonneg (monitorBWignerNum csumN0 lam d) ↔ 4 * lam ≤ d) := by
  have hAt0 : monitorBWignerNum csumN0 lam d 0 0 0 0 = d - 4 * lam := by
    unfold monitorBWignerNum
    rw [csumN0_0000.1, csumN0_0000.2]
    grind
  refine ⟨?_, hAt0, ⟨?_, ?_⟩⟩
  · intro q p
    have h := allFin3_sound _ (allFin3_sound _ csumN0_marg_classical_all q) p
    simp only [Bool.and_eq_true, decide_eq_true_eq] at h
    exact h
  · intro hnn
    have h00 := hnn 0 0 0 0
    rw [hAt0] at h00
    omega
  · intro hCrit q1 p1 q2 p2
    unfold monitorBWignerNum
    have hAll := allFin81_sound _ csumN0_coeffs_all q1 p1 q2 p2
    simp only [Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq] at hAll
    rcases hAll with ((((⟨hc1, hc2⟩ | ⟨hc1, hc2⟩) | ⟨hc1, hc2⟩) | ⟨hc1, hc2⟩) | ⟨hc1, hc2⟩)
    · rw [hc1, hc2]; omega
    · rw [hc1, hc2]; omega
    · rw [hc1, hc2]; omega
    · rw [hc1, hc2]; omega
    · rw [hc1, hc2]; omega

end EleDynamicalMagic
